/**
 * Sends "Sexual image of a minor" to the server (story S1-E10-18, REPORT-1; Nora, SAFETY, 22 and
 * 23 Dec 2026).
 *
 * Who calls it: hooks/useAbuseImageStep.ts (the case page) and api/picturesToCheck.ts (Pictures to
 * check), and hooks/useAbuseImageFileRetry.ts for "Try again" (S1-E10-27). What it calls next: POST /api/abuse-image (server/abuse-image.ts), which hides the
 * picture, saves its record and deletes the file, in that order. It is one press on the server
 * because the record needs the file's fingerprint, which a browser could make up.
 */
import {
  abuseImageFailureSchema,
  abuseImageOutcomeSchema,
  type AbuseImageFailure,
  type AbuseImageFile,
  type AbuseImageOutcome,
  type AbuseImageRequest,
} from '@/schemas/abuseImage';
import type { AppSupabaseClient } from '@/lib/supabase';

import { ModerationError, type ModerationFailure } from './moderationQueue';

/** What each answer of the server means on the page. */
const failureOnPage: Record<AbuseImageFailure, ModerationFailure> = {
  invalid: 'refused',
  signed_out: 'not_allowed',
  not_allowed: 'not_allowed',
  refused: 'refused',
  unreachable: 'unreachable',
  hidden_not_recorded: 'hidden_not_recorded',
  file_not_deleted: 'file_not_deleted',
};

/**
 * Calls the server as the signed-in moderator.
 *
 * @param client - the shared Supabase client (for the moderator's own sign-in token)
 * @param method - POST for the whole step, DELETE for the file alone
 * @param sent - the request's body
 * @returns whether the server said yes, and its answer
 * Errors: throws ModerationError 'unreachable' when there is no answer.
 */
async function callServer(client: AppSupabaseClient, method: 'POST' | 'DELETE', sent: unknown) {
  const { data } = await client.auth.getSession();
  const response = await fetch('/api/abuse-image', {
    method,
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${data.session?.access_token ?? ''}`,
    },
    body: JSON.stringify(sent),
  }).catch(() => null);
  if (response === null) throw new ModerationError('unreachable');
  const body: unknown = await response.json().catch(() => null);
  return { isOk: response.ok, body };
}

/** The error for an answer that isn't a yes, in words the page can explain. */
function errorFor(body: unknown): ModerationError {
  const answer = abuseImageFailureSchema.safeParse(body);
  return new ModerationError(answer.success ? failureOnPage[answer.data.error] : 'unreachable');
}

/**
 * Hides the picture, saves the record, closes the account and deletes the file.
 *
 * @param client - the shared Supabase client (for the moderator's own sign-in token)
 * @param request - the case, the words for the police, the two notices and the note
 * @returns what happened to the account (a staff account stays open), and the file when it couldn't
 *   be deleted (S1-E10-27)
 * Errors: throws ModerationError: 'hidden_not_recorded' when the picture is hidden but its record
 *   isn't saved, so the file is kept and the moderator presses again; else as failureOnPage says.
 */
export async function rejectAbuseImage(
  client: AppSupabaseClient,
  request: AbuseImageRequest,
): Promise<AbuseImageOutcome> {
  const { isOk, body } = await callServer(client, 'POST', request);
  const outcome = abuseImageOutcomeSchema.safeParse(body);
  if (isOk && outcome.success) return outcome.data;
  throw errorFor(body);
}

/**
 * "Try again": deletes only the file, which the step couldn't delete (S1-E10-27).
 *
 * @param client - the shared Supabase client (for the moderator's own sign-in token)
 * @param file - the file, as the step's answer named it
 * Errors: throws ModerationError: 'file_not_deleted' when the file is still there.
 */
export async function deleteAbuseImageFile(
  client: AppSupabaseClient,
  file: AbuseImageFile,
): Promise<void> {
  const { isOk, body } = await callServer(client, 'DELETE', file);
  if (!isOk) throw errorFor(body);
}
