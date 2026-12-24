/**
 * The age check's server side (story S1-E2-08, part 08a; ADR 0010).
 *
 * The addresses, all under /api/age-check/:
 * - POST start, with the person's own sign-in ({"from":"app"} in the body only chooses the page the
 *   check ends on, S1-E16-21): asks the database which age line to check
 *   (my_age_check()), creates a session at the service (Didit or Yoti) with a fresh random
 *   reference_id, links it to the person through begin_age_check() signed with AGE_CHECK_SECRET, and answers only the session
 *   ID, our SDK ID and the page to open (criterion 1);
 * - POST webhook, from the service with no sign-in: checks its signature, fetches the result
 *   from the service, and stores it signed with AGE_CHECK_SECRET (criteria 4 and 5): a face age
 *   estimate from Didit through record_face_age_check(), which compares it with the date of birth
 *   on file and decides (DIDIT-1), anything else through record_age_check_result(); an unsigned
 *   call is refused before anything else;
 * - GET stub/check and stub/finish: the stand-in's own page and its choice, only while YOTI is
 *   "stub" (server/age-check/stub.ts).
 * No service key is used (CLAUDE.md rule 2): the start acts as the person, the webhook as a
 * visitor whose write only counts when signed. Nothing about the person or the check is logged
 * (rule 12). No picture or document ever reaches our server, and Didit's age estimate passes
 * through once, straight to the database, which never stores it (rule 5).
 * Who calls it: functions/api/age-check/[[path]].ts on Cloudflare, server/pages-functions-plugin.ts
 * locally; src/features/age-check/ calls start.
 */
import type { AgeCheckFailure, AgeCheckResult } from '../src/schemas/ageCheck';

import { ageCheckReturnUrl, comesFromApp } from './age-check/app-return';
import { ageCheckService, usesStandIn, type AgeCheckSettings } from './age-check/index';
import { standInCheckPage, standInNotification } from './age-check/stub';
import type { AgeCheckService } from './age-check/types';
import { bearerToken } from './picture-check';
import { hmacHex } from './signup-context';

/** What the handler needs from its surroundings. */
export interface AgeCheckOptions {
  supabaseUrl: string;
  anonKey: string;
  /** AGE_CHECK_SECRET; the same value is in Vault as age_check_secret. */
  secret: string | undefined;
  settings: AgeCheckSettings;
}

/** The answer's HTTP status for each failure. */
const statusForFailure: Record<AgeCheckFailure, number> = {
  signed_out: 401,
  not_needed: 409,
  unavailable: 503,
  unreachable: 503,
};

/** What my_age_check() answers that the start step reads. */
interface MyAgeCheck {
  outcome: string;
  threshold?: number;
  /** The youngest a face may look in the person's country: 13, or 16 in Australia (DIDIT-1). */
  face_minimum_age?: number;
  can_start?: boolean;
}

/**
 * A JSON answer that no cache keeps.
 *
 * @returns the response
 */
function json(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' },
  });
}

/**
 * Calls one database function, as the person (their token) or as a visitor (the anon key).
 *
 * @returns the function's answer, or null when the database refused or didn't answer
 */
async function callDatabase<T>(
  options: AgeCheckOptions,
  name: string,
  body: Record<string, unknown>,
  token: string | null,
): Promise<T | null> {
  const response = await fetch(`${options.supabaseUrl}/rest/v1/rpc/${name}`, {
    method: 'POST',
    headers: {
      apikey: options.anonKey,
      Authorization: `Bearer ${token ?? options.anonKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(body),
  }).catch(() => null);
  if (response === null || !response.ok) return null;
  return (await response.json()) as T;
}

/**
 * POST start: a new session at the age check service, linked to the person.
 *
 * @returns { sessionId, sdkId, checkUrl }, or { error } with its status
 */
async function start(
  request: Request,
  options: AgeCheckOptions & { secret: string },
  service: AgeCheckService,
): Promise<Response> {
  const fail = (failure: AgeCheckFailure) => json({ error: failure }, statusForFailure[failure]);
  // Step 1: the person's own sign-in.
  const token = bearerToken(request);
  if (token === null) return fail('signed_out');
  // Step 2: which line to check, and whether a check can start at all.
  const mine = await callDatabase<MyAgeCheck>(options, 'my_age_check', {}, token);
  if (mine === null) return fail('unavailable');
  if (mine.outcome !== 'ok' || mine.can_start !== true || mine.threshold === undefined)
    return fail('not_needed');
  // Step 3: the session at the service, with a reference that says nothing about the person. A check
  // from an app ends on the page that opens the app again; everything else about it is the same.
  const origin = new URL(request.url).origin;
  const created = await service.createSession({
    threshold: mine.threshold,
    faceMinimumAge: mine.face_minimum_age ?? 13,
    referenceId: crypto.randomUUID(),
    returnUrl: ageCheckReturnUrl(origin, await comesFromApp(request)),
    notificationUrl: `${origin}/api/age-check/webhook`,
  });
  if (created === null) return fail('unreachable');
  // Step 4: the signed link between the session and the person.
  const payload = `begin|${created.sessionId}|${mine.threshold}`;
  const begun = await callDatabase<{ outcome: string }>(
    options,
    'begin_age_check',
    {
      yoti_session_id: created.sessionId,
      threshold: mine.threshold,
      signature: await hmacHex(payload, options.secret),
    },
    token,
  );
  if (begun === null) return fail('unavailable');
  if (begun.outcome !== 'ok') return fail('not_needed');
  return json(
    { sessionId: created.sessionId, sdkId: service.sdkId, checkUrl: created.checkUrl },
    200,
  );
}

/**
 * Stores one finished session's result, signed. A face age estimate (Didit, DIDIT-1) goes to
 * record_face_age_check(), where the database compares it with the date of birth on file and
 * decides the result itself (Robert, 11 Dec 2026: the database checks it again); the estimate is
 * never kept or logged (CLAUDE.md rule 5). Every other result goes to record_age_check_result().
 *
 * @returns true when the database took it
 */
async function storeResult(
  options: AgeCheckOptions & { secret: string },
  sessionId: string,
  result: AgeCheckResult,
): Promise<boolean> {
  // A face estimate: the database makes the decision from the date of birth it holds.
  if (result.outcome === 'passed' && result.estimatedAge !== undefined) {
    const facePayload = `face|${sessionId}|${result.estimatedAge}`;
    const judged = await callDatabase<{ outcome: string }>(
      options,
      'record_face_age_check',
      {
        yoti_session_id: sessionId,
        estimated_age: result.estimatedAge,
        signature: await hmacHex(facePayload, options.secret),
      },
      null,
    );
    return judged !== null;
  }
  // Any other result: passed or failed with its method, as before.
  const payload = `result|${sessionId}|${result.outcome}|${result.method}`;
  const stored = await callDatabase<{ outcome: string }>(
    options,
    'record_age_check_result',
    {
      yoti_session_id: sessionId,
      outcome: result.outcome,
      method: result.method,
      signature: await hmacHex(payload, options.secret),
    },
    null,
  );
  return stored !== null;
}

/**
 * A notification: verified, its result fetched from the service, then stored.
 *
 * @param rawBody - the notification exactly as it arrived (its signature covers these bytes)
 * @returns 200 when handled (stored, or nothing to store yet); 401 for an unsigned call; 503
 *   when the database didn't answer, so the service tries again
 */
export async function handleNotification(
  rawBody: string,
  headers: Headers,
  options: AgeCheckOptions & { secret: string },
  service: AgeCheckService,
): Promise<Response> {
  // Step 1: the service's signature, before anything else (criterion 4).
  const sessionId = await service.readNotification(rawBody, headers);
  if (sessionId === null) return json({ error: 'not_signed' }, 401);
  // Step 2: the result from the service itself; nothing to store while it isn't finished.
  const result = await service.fetchResult(sessionId, rawBody);
  if (result === null) return json({ stored: false }, 200);
  // Step 3: only the result, its date and its method are stored (criterion 5).
  const isStored = await storeResult(options, sessionId, result);
  if (!isStored) return json({ error: 'unavailable' }, 503);
  // Step 4: once our copy is safe, the service deletes its own (Didit; Privacy notice 1.3). Only
  // after storing, so a retry after a database outage can still fetch the result. A failed delete
  // doesn't fail the notification: the service's own retention removes the session later.
  await forgetAtService(service, sessionId);
  return json({ stored: true }, 200);
}

/**
 * Asks the service to delete a finished session, when it can. Never throws.
 *
 * @param sessionId - the session whose result was just stored
 */
async function forgetAtService(service: AgeCheckService, sessionId: string): Promise<void> {
  if (service.forgetSession === undefined) return;
  await service.forgetSession(sessionId).catch(() => false);
}

/**
 * GET stub/finish: the stand-in page's choice, sent to our own webhook logic, then back to the
 * return page.
 *
 * @returns a redirect to /age-check/return, or to the app's page for a check from an app
 */
async function standInFinish(
  request: Request,
  options: AgeCheckOptions & { secret: string },
  service: AgeCheckService,
): Promise<Response> {
  const query = new URL(request.url).searchParams;
  const origin = new URL(request.url).origin;
  const outcome = query.get('outcome') === 'passed' ? 'passed' : 'failed';
  const method = query.get('method') === 'id_document' ? 'id_document' : 'facial_estimation';
  const body = await standInNotification(query.get('sessionId') ?? '', { outcome, method });
  await handleNotification(body, new Headers(), options, service);
  return Response.redirect(ageCheckReturnUrl(origin, query.get('from') === 'app'), 303);
}

/**
 * Sends a request that has the secret and a service to its address.
 *
 * @returns the answer, or 404 for an unknown address
 */
async function route(
  path: string,
  request: Request,
  ready: AgeCheckOptions & { secret: string },
  service: AgeCheckService,
): Promise<Response> {
  const call = `${request.method} ${path}`;
  if (call === 'POST start') return start(request, ready, service);
  if (call === 'POST webhook')
    return handleNotification(await request.text(), request.headers, ready, service);
  if (call === 'GET stub/finish') return standInFinish(request, ready, service);
  return json({ error: 'not_found' }, 404);
}

/**
 * Answers every /api/age-check/ address.
 *
 * @param request - the request
 * @param options - the database, the secret and the service's settings
 * @returns the answer; 404 for an unknown address or a stand-in page while the stand-in is off;
 *   503 without the secret, a named service or that service's credentials (SETTINGS-1)
 * Errors: none thrown; nothing is logged.
 */
export async function handleAgeCheck(
  request: Request,
  options: AgeCheckOptions,
): Promise<Response> {
  const address = new URL(request.url);
  const path = address.pathname.replace(/^\/api\/age-check\//, '');
  // Step 1: the stand-in's pages exist only while the stand-in is on.
  if (path.startsWith('stub/') && !usesStandIn(options.settings))
    return json({ error: 'not_found' }, 404);
  if (path === 'stub/check' && request.method === 'GET')
    return standInCheckPage(request, address.origin);
  // Step 2: everything else needs the secret and a service.
  const service = ageCheckService(options.settings, address.origin);
  if (!options.secret || service === null) return json({ error: 'unavailable' }, 503);
  // Step 3: the address.
  return route(path, request, { ...options, secret: options.secret }, service);
}
