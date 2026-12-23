/**
 * "Sexual image of a minor": hides the picture, keeps its record, then deletes the file, in that
 * order and in separate saved steps (story S1-E10-18, REPORT-1; Nora, SAFETY, 22 and 23 Dec 2026).
 *
 * Why the server does it: the record must hold the file's SHA-256 fingerprint, which the police can
 * match. While the picture check is off (PICTURES-LIVE, Robert, 18 Dec 2026) nothing works it out at
 * upload, and a fingerprint sent by a browser would prove nothing.
 *
 * What it does, in order, always with the moderator's own sign-in (CLAUDE.md rule 2, no service key):
 * 1. checks the request against the shared schema (src/schemas/abuseImage.ts);
 * 2. admin_hide_abuse_image() hides the picture from everyone at once and says where the file is;
 * 3. reads the file and works out its fingerprint, unless the picture check already kept one;
 * 4. signs the fingerprint with SIGNUP_CONTEXT_SECRET, the secret the database already shares with
 *    this server (Vault: signup_context_secret), and admin_reject_abuse_image() saves the record,
 *    closes the account and holds the uploader's notice back;
 * 5. deletes the file. If that call fails, the storage sweep the database started deletes it.
 * When step 3 or 4 fails the picture stays hidden and its file is kept, and the answer says so, so
 * the moderator can press again.
 * Nothing about the picture or a person is logged (CLAUDE.md rule 12).
 * Who calls it: functions/api/abuse-image.ts on Cloudflare, server/pages-functions-plugin.ts
 * locally; the staff screens call POST /api/abuse-image.
 */
import {
  abuseImageOutcomeSchema,
  abuseImageRequestSchema,
  type AbuseImageFailure,
  type AbuseImageOutcome,
  type AbuseImageRequest,
} from '../src/schemas/abuseImage';

import { bearerToken, sha256Hex } from './picture-check';
import { hmacHex } from './signup-context';

/** What the handler needs from its surroundings. */
export interface AbuseImageOptions {
  supabaseUrl: string;
  anonKey: string;
  /** SIGNUP_CONTEXT_SECRET; without it no fingerprint can be signed, so no record is saved. */
  secret: string | undefined;
}

/** The options with the moderator's own token: every call is made as them. */
interface AsModerator extends AbuseImageOptions {
  token: string;
}

/** Where the hidden picture's file is, as admin_hide_abuse_image() answers. */
interface HiddenPicture {
  pictureId: string;
  bucket: string;
  path: string;
  /** True when the picture check kept the fingerprint at upload. */
  hasHash: boolean;
}

/** The headers for a call made as the moderator. */
function headersFor(caller: AsModerator): Record<string, string> {
  return { apikey: caller.anonKey, Authorization: `Bearer ${caller.token}` };
}

/**
 * Calls one database function as the moderator.
 *
 * @param caller - the database and the token
 * @param name - the function
 * @param parameters - its arguments
 * @returns the response, or null when the database didn't answer
 */
async function callDatabase(
  caller: AsModerator,
  name: string,
  parameters: Record<string, unknown>,
): Promise<Response | null> {
  return fetch(`${caller.supabaseUrl}/rest/v1/rpc/${name}`, {
    method: 'POST',
    headers: { ...headersFor(caller), 'Content-Type': 'application/json' },
    body: JSON.stringify(parameters),
  }).catch(() => null);
}

/**
 * Why the database refused to hide the picture.
 *
 * @param response - its answer, or null when there was none
 * @returns not_allowed without the permissions, refused for a case that isn't an open picture case,
 *   else unreachable
 */
async function hideFailure(response: Response | null): Promise<AbuseImageFailure> {
  const refusal = (await response?.json().catch(() => null)) as { code?: string } | null;
  if (refusal?.code === '42501') return 'not_allowed';
  return refusal?.code === '23514' ? 'refused' : 'unreachable';
}

/**
 * Reads the hidden file and signs its fingerprint, so the database knows this server worked it out.
 *
 * @param caller - the database, the token and the secret
 * @param picture - where the file is
 * @returns the two hash arguments of admin_reject_abuse_image(), or none when the file couldn't be
 *   read or there is no secret: the database then refuses, unless it already keeps a fingerprint
 */
async function signedFingerprint(
  caller: AsModerator,
  picture: HiddenPicture,
): Promise<{ hash_payload?: string; hash_signature?: string }> {
  if (picture.hasHash || caller.secret === undefined || caller.secret === '') return {};
  const address = `${caller.supabaseUrl}/storage/v1/object/authenticated/${picture.bucket}/${picture.path}`;
  const response = await fetch(address, { headers: headersFor(caller) }).catch(() => null);
  if (response === null || !response.ok) return {};
  const bytes = await response.arrayBuffer().catch(() => null);
  if (bytes === null) return {};
  const payload = JSON.stringify({
    // The purpose keeps a sign-up token, made with the same secret, from passing as a fingerprint.
    purpose: 'abuse_image',
    pictureId: picture.pictureId,
    fileSha256: await sha256Hex(new Uint8Array(bytes)),
    issuedAt: Math.floor(Date.now() / 1000),
  });
  return { hash_payload: payload, hash_signature: await hmacHex(payload, caller.secret) };
}

/**
 * Saves the record, closes the account and holds the notice back.
 *
 * @returns what happened to the account, or null when the database didn't confirm the record: the
 *   caller then keeps the file
 */
async function saveRecord(
  caller: AsModerator,
  picture: HiddenPicture,
  request: AbuseImageRequest,
): Promise<AbuseImageOutcome | null> {
  const response = await callDatabase(caller, 'admin_reject_abuse_image', {
    target_case_id: request.caseId,
    police_description: request.policeDescription,
    picture_message: request.pictureMessage,
    account_message: request.accountMessage,
    note_text: request.note,
    ...(await signedFingerprint(caller, picture)),
  });
  if (response === null || !response.ok) return null;
  const outcome = abuseImageOutcomeSchema.safeParse(await response.json().catch(() => null));
  return outcome.success ? outcome.data : null;
}

/** Deletes the file as the moderator; the storage sweep is the fallback, so a failure is no error. */
async function deleteFile(caller: AsModerator, picture: HiddenPicture): Promise<void> {
  await fetch(`${caller.supabaseUrl}/storage/v1/object/${picture.bucket}/${picture.path}`, {
    method: 'DELETE',
    headers: headersFor(caller),
  }).catch(() => null);
}

/** The HTTP status of each failure. */
const failureStatus: Record<AbuseImageFailure, number> = {
  invalid: 400,
  signed_out: 401,
  not_allowed: 403,
  refused: 409,
  unreachable: 503,
  hidden_not_recorded: 503,
};

/** A JSON answer that no cache keeps. */
function answer(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' },
  });
}

/** The answer when the step didn't finish. */
function failed(failure: AbuseImageFailure): Response {
  return answer({ error: failure }, failureStatus[failure]);
}

/**
 * Answers POST /api/abuse-image.
 *
 * @param request - the request (abuseImageRequestSchema) with the moderator's token
 * @param options - the database and the secret
 * @returns 200 with { accountClosed, uploaderIsStaff } once the record is saved, else { error } with one of abuseImageFailures
 * Errors: none thrown; nothing is logged.
 */
export async function handleAbuseImage(
  request: Request,
  options: AbuseImageOptions,
): Promise<Response> {
  // Step 1: the schema and the token.
  const parsed = abuseImageRequestSchema.safeParse(await request.json().catch(() => null));
  if (!parsed.success) return failed('invalid');
  const token = bearerToken(request);
  if (token === null) return failed('signed_out');
  const caller = { ...options, token };
  // Step 2: hide it first, in its own saved step: nobody sees it even if everything below fails.
  const hidden = await callDatabase(caller, 'admin_hide_abuse_image', {
    target_case_id: parsed.data.caseId,
  });
  if (hidden === null || !hidden.ok) return failed(await hideFailure(hidden));
  const picture = (await hidden.json()) as HiddenPicture;
  // Steps 3 and 4: the fingerprint and the record. Without them the file must stay.
  const outcome = await saveRecord(caller, picture, parsed.data);
  if (outcome === null) return failed('hidden_not_recorded');
  // Step 5: the file goes the moment its record is kept.
  await deleteFile(caller, picture);
  return answer(outcome, 200);
}
