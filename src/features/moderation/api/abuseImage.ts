/**
 * Sends "Sexual image of a minor" to the server (story S1-E10-18, REPORT-1; Nora, SAFETY, 22 and
 * 23 Dec 2026).
 *
 * Who calls it: hooks/useAbuseImageStep.ts (the case page) and api/picturesToCheck.ts (Pictures to
 * check). What it calls next: POST /api/abuse-image (server/abuse-image.ts), which hides the
 * picture, saves its record and deletes the file, in that order. It is one press on the server
 * because the record needs the file's fingerprint, which a browser could make up.
 */
import {
  abuseImageFailureSchema,
  abuseImageOutcomeSchema,
  type AbuseImageFailure,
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
};

/**
 * Hides the picture, saves the record, closes the account and deletes the file.
 *
 * @param client - the shared Supabase client (for the moderator's own sign-in token)
 * @param request - the case, the words for the police, the two notices and the note
 * @returns what happened to the account: a staff account stays open
 * Errors: throws ModerationError: 'hidden_not_recorded' when the picture is hidden but its record
 *   isn't saved, so the file is kept and the moderator presses again; else as failureOnPage says.
 */
export async function rejectAbuseImage(
  client: AppSupabaseClient,
  request: AbuseImageRequest,
): Promise<AbuseImageOutcome> {
  const { data } = await client.auth.getSession();
  const response = await fetch('/api/abuse-image', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${data.session?.access_token ?? ''}`,
    },
    body: JSON.stringify(request),
  }).catch(() => null);
  if (response === null) throw new ModerationError('unreachable');
  const body: unknown = await response.json().catch(() => null);
  const outcome = abuseImageOutcomeSchema.safeParse(body);
  if (response.ok && outcome.success) return outcome.data;
  const answer = abuseImageFailureSchema.safeParse(body);
  throw new ModerationError(answer.success ? failureOnPage[answer.data.error] : 'unreachable');
}
