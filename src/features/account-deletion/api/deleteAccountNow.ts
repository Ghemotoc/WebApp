/**
 * The calls of Delete now (story S1-E13-16; GDPR art. 17).
 *
 * Who calls it: the hooks in ../hooks/useDeleteAccountNow.ts.
 * What it calls next: POST /api/delete-account-now (server/delete-account-now.ts), which deletes the
 * account as this person and sends the one email that confirms it, and my_account_deletion_effects()
 * (supabase/migrations/…_s1_e13_16_delete_now.sql) for what other people lose.
 */
import type { AppSupabaseClient } from '@/lib/supabase';
import {
  deleteNowAnswerSchema,
  deleteNowErrorSchema,
  type DeleteNowFailure,
} from '@/schemas/deleteAccountNow';

/** Deleted, with whether the email left, or why nothing was deleted. */
export type DeleteNowOutcome =
  { outcome: 'deleted'; emailSent: boolean } | { outcome: DeleteNowFailure };

/** What other people lose with the account, counted. */
export interface DeletionEffects {
  classes: number;
  spaces: number;
  contestEntries: number;
}

/**
 * Deletes the signed-in person's account at once.
 *
 * @param client - the shared Supabase client, for the person's own sign-in
 * @returns deleted, or why not; 'unavailable' when the answer never came
 */
export async function deleteAccountNow(client: AppSupabaseClient): Promise<DeleteNowOutcome> {
  // Step 1: our server deletes as this person, so it gets their own sign-in and nothing else.
  const { data } = await client.auth.getSession();
  const accessToken = data.session?.access_token;
  if (accessToken === undefined) return { outcome: 'signed_out' };
  const response = await fetch('/api/delete-account-now', {
    method: 'POST',
    headers: { Authorization: `Bearer ${accessToken}` },
  }).catch(() => null);
  // Step 2: its answer, or its refusal in one of the words we know.
  const body: unknown = await response?.json().catch(() => null);
  const answer = deleteNowAnswerSchema.safeParse(body);
  if (response?.ok === true && answer.success) {
    return { outcome: 'deleted', emailSent: answer.data.emailSent };
  }
  const refusal = deleteNowErrorSchema.safeParse(body);
  return { outcome: refusal.success ? refusal.data.error : 'unavailable' };
}

/**
 * Counts what other people lose with the account.
 *
 * @param client - the shared Supabase client
 * @returns the classes and spaces it runs and its entries in contests still open
 * Errors: throws when the database can't be reached or the person is signed out.
 */
export async function fetchDeletionEffects(client: AppSupabaseClient): Promise<DeletionEffects> {
  const { data, error } = await client.rpc('my_account_deletion_effects');
  if (error !== null) throw new Error(`Could not count the effects: ${error.message}`);
  const reply = data as { classes: number; spaces: number; contest_entries: number };
  return {
    classes: reply.classes,
    spaces: reply.spaces,
    contestEntries: reply.contest_entries,
  };
}
