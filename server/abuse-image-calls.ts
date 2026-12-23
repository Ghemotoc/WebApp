/**
 * The calls and answers "Sexual image of a minor" and its "Try again" share (stories S1-E10-18 and
 * S1-E10-27). Every call is made with the moderator's own sign-in, never a service key (CLAUDE.md
 * rule 2), and nothing is logged (rule 12).
 *
 * Who calls it: server/abuse-image.ts and server/abuse-image-file.ts. What it calls next: the
 * database's functions through Supabase's REST address.
 */
import type { AbuseImageFailure } from '../src/schemas/abuseImage';

/** What the handlers need from their surroundings. */
export interface AbuseImageOptions {
  supabaseUrl: string;
  anonKey: string;
  /** SIGNUP_CONTEXT_SECRET; without it no fingerprint can be signed, so no record is saved. */
  secret: string | undefined;
}

/** The options with the moderator's own token: every call is made as them. */
export interface AsModerator extends AbuseImageOptions {
  token: string;
}

/** The headers for a call made as the moderator. */
export function headersFor(caller: AsModerator): Record<string, string> {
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
export async function callDatabase(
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
 * Where a file is on Supabase Storage. Uploaders choose file names, so a "?", "#" or "%" in one is
 * encoded: otherwise the call would miss the file.
 *
 * @param caller - the database's address
 * @param route - Storage's route, such as "object" or "object/authenticated"
 * @param file - the bucket and path
 * @returns the full address
 */
export function storageAddress(
  caller: AsModerator,
  route: string,
  file: { bucket: string; path: string },
): string {
  const path = file.path.split('/').map(encodeURIComponent).join('/');
  return `${caller.supabaseUrl}/storage/v1/${route}/${file.bucket}/${path}`;
}

/** The HTTP status of each failure. */
const failureStatus: Record<AbuseImageFailure, number> = {
  invalid: 400,
  signed_out: 401,
  not_allowed: 403,
  refused: 409,
  unreachable: 503,
  hidden_not_recorded: 503,
  file_not_deleted: 503,
};

/** A JSON answer that no cache keeps. */
export function answer(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' },
  });
}

/** The answer when the step didn't finish. */
export function failed(failure: AbuseImageFailure): Response {
  return answer({ error: failure }, failureStatus[failure]);
}
