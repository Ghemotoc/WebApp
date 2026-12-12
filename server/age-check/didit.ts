/**
 * Didit's face age estimation (bundle DIDIT-1; ADR 0010, Didit section), used only when
 * AGE_CHECK_SERVICE is "didit" and our credentials are set.
 *
 * Robert, 11 Dec 2026, 11:18 and 11:21 UTC: everyone types a full date of birth; in the UK,
 * Australia and Brazil (the age_check_countries setting) Didit's face age estimation then tests
 * whether that date is believable. Face only, no ID document, until revenue allows more.
 *
 * - createSession: POST /v3/session/ with our API key (a Cloudflare secret, never the browser),
 *   the Didit workflow for the person's country (AGE_ESTIMATION only, no face template kept:
 *   under 13 declined in the UK and Brazil, under 16 in Australia) and a random vendor_data that
 *   says nothing about the person.
 * - readNotification: Didit signs each webhook with HMAC-SHA256 over the raw body (X-Signature)
 *   and sends X-Timestamp; an unsigned, wrongly signed or stale call is refused before anything
 *   else happens.
 * - fetchResult: GET /v3/session/{id}/decision/, so the result always comes from Didit itself.
 *   The estimated age goes once, signed, to record_face_age_check(), where the database compares
 *   it with the date of birth on file and the country's minimum age and keeps only the result:
 *   the estimate is never stored or logged (CLAUDE.md rule 5).
 * - forgetSession: DELETE /v3/session/{id}/delete/ once the result is stored, so Didit keeps no
 *   face or session data (Privacy notice 1.3; LEGAL, 12 Dec 2026). A 404 means it is already
 *   gone. If the call fails, Didit's console retention (set to its minimum, one month) deletes it.
 * Who calls it: server/age-check/index.ts.
 */
import type { AgeCheckResult } from '../../src/schemas/ageCheck';
import { hmacHex } from '../signup-context';

import type { AgeCheckService, NewAgeCheckSession } from './types';

/** Didit's verification API. */
const diditAddress = 'https://verification.didit.me';

/** The header with Didit's HMAC-SHA256 signature of the raw body (hex). */
export const diditSignatureHeader = 'x-signature';

/** The header with the moment Didit signed the webhook, in Unix seconds. */
export const diditTimestampHeader = 'x-timestamp';

/** A webhook older or newer than this many seconds is refused (Didit's own advice). */
const freshSeconds = 300;

/** Our Didit credentials and the workflow that runs the face check. */
export interface DiditCredentials {
  apiKey: string;
  /** The webhook destination's signing secret, exactly as Didit shows it. */
  webhookSecret: string;
  /** The STABLE workflow_id of "Age check: face only, 13+ (UK, AU, BR)": the UK and Brazil. */
  workflowId: string;
  /** The STABLE workflow_id of "Age check: face only, 16+ (AU)": Australia, where sign-up is
   * blocked under 16 (Robert, 11 Dec 2026, 11:34 UTC: two workflows, so Didit itself turns away
   * a face under the country's line; the database still judges again). */
  workflowIdSixteen: string;
}

/**
 * The workflow for a session: the 16+ one when the person's country needs a face of 16 or over,
 * otherwise the 13+ one.
 *
 * @returns the workflow_id to start
 */
export function diditWorkflowFor(
  session: NewAgeCheckSession,
  credentials: DiditCredentials,
): string {
  const faceMinimumAge = session.faceMinimumAge ?? 13;
  return faceMinimumAge >= 16 ? credentials.workflowIdSixteen : credentials.workflowId;
}

/** The parts of Didit's decision we read. */
export interface DiditDecision {
  status?: string;
  liveness_checks?: { status?: string; age_estimation?: unknown }[] | null;
}

/**
 * The request body for a new session: the workflow, a reference with no personal data and
 * where to send the person back.
 *
 * @returns Didit's session settings
 */
export function diditSessionBody(
  session: NewAgeCheckSession,
  workflowId: string,
): Record<string, unknown> {
  return {
    workflow_id: workflowId,
    vendor_data: session.referenceId,
    callback: session.returnUrl,
  };
}

/**
 * Turns Didit's decision into ours. Approved with an estimate passes Didit's own checks (a live
 * face, 13 or over) and carries the estimate in whole years, as Didit compares ages; the
 * database then decides whether it matches the date of birth. Declined (under 13, a spoof, no
 * face) and In Review (nobody works Didit's review queue) fail; anything else (not started,
 * still going, expired, abandoned) stores nothing.
 *
 * @returns the result, or null
 */
export function resultFromDidit(decision: DiditDecision): AgeCheckResult | null {
  const method = 'facial_estimation';
  if (decision.status === 'Declined' || decision.status === 'In Review')
    return { outcome: 'failed', method };
  if (decision.status !== 'Approved') return null;
  const estimate = decision.liveness_checks?.find(
    (check) => typeof check.age_estimation === 'number',
  )?.age_estimation;
  // Without an estimate the database has nothing to compare, so the check fails rather than pass.
  if (typeof estimate !== 'number' || estimate < 1) return { outcome: 'failed', method };
  return { outcome: 'passed', method, estimatedAge: Math.min(120, Math.floor(estimate)) };
}

/**
 * Compares two texts in constant time, so a wrong signature takes as long as a nearly right one.
 *
 * @returns true when they are the same
 */
function sameText(first: string, second: string): boolean {
  if (first.length !== second.length) return false;
  let difference = 0;
  for (let index = 0; index < first.length; index += 1)
    difference |= first.charCodeAt(index) ^ second.charCodeAt(index);
  return difference === 0;
}

/**
 * Checks a webhook's signature and age.
 *
 * @param nowSeconds - the clock, passed in so the tests can fix it
 * @returns true only for a fresh webhook signed with our secret
 */
export async function isSignedByDidit(
  rawBody: string,
  headers: Headers,
  secret: string,
  nowSeconds: number,
): Promise<boolean> {
  const signature = (headers.get(diditSignatureHeader) ?? '').toLowerCase();
  const timestamp = Number.parseInt(headers.get(diditTimestampHeader) ?? '', 10);
  if (signature === '' || !Number.isFinite(timestamp)) return false;
  if (Math.abs(nowSeconds - timestamp) > freshSeconds) return false;
  return sameText(await hmacHex(rawBody, secret), signature);
}

/**
 * The session a webhook names.
 *
 * @returns the ID, or null when the body isn't a session webhook
 */
function sessionIdFrom(rawBody: string): string | null {
  try {
    const body = JSON.parse(rawBody) as { session_id?: unknown };
    return typeof body.session_id === 'string' && body.session_id !== '' ? body.session_id : null;
  } catch {
    return null;
  }
}

/**
 * The real Didit service.
 *
 * @param credentials - our API key, webhook secret and workflow
 * @returns the service
 */
export function realDidit(credentials: DiditCredentials): AgeCheckService {
  const headers = { 'x-api-key': credentials.apiKey, 'Content-Type': 'application/json' };
  return {
    sdkId: '',
    createSession: async (session) => {
      const response = await fetch(`${diditAddress}/v3/session/`, {
        method: 'POST',
        headers,
        body: JSON.stringify(diditSessionBody(session, diditWorkflowFor(session, credentials))),
      }).catch(() => null);
      if (response === null || !response.ok) return null;
      const created = (await response.json().catch(() => ({}))) as {
        session_id?: unknown;
        url?: unknown;
      };
      if (typeof created.session_id !== 'string' || typeof created.url !== 'string') return null;
      return { sessionId: created.session_id, checkUrl: created.url };
    },
    readNotification: async (rawBody, requestHeaders) => {
      const nowSeconds = Math.floor(Date.now() / 1000);
      const isSigned = await isSignedByDidit(
        rawBody,
        requestHeaders,
        credentials.webhookSecret,
        nowSeconds,
      );
      return isSigned ? sessionIdFrom(rawBody) : null;
    },
    fetchResult: async (sessionId) => {
      const address = `${diditAddress}/v3/session/${encodeURIComponent(sessionId)}/decision/`;
      const response = await fetch(address, { headers }).catch(() => null);
      if (response === null || !response.ok) return null;
      const decision = (await response.json().catch(() => ({}))) as DiditDecision;
      return resultFromDidit(decision);
    },
    forgetSession: async (sessionId) => {
      const address = `${diditAddress}/v3/session/${encodeURIComponent(sessionId)}/delete/`;
      const response = await fetch(address, { method: 'DELETE', headers }).catch(() => null);
      // 404: Didit has no such session any more (deleted earlier, or by its own retention).
      return response !== null && (response.ok || response.status === 404);
    },
  };
}
