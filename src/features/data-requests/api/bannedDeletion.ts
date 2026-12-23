/**
 * The deletion a banned person asked for: where it stands, planning it, stopping it and letting it
 * happen the next night (S1-E13-11; Laura, LEGAL, and Vera, PRIVACY, 23 Dec 2026; GDPR art. 17).
 *
 * Who calls it: hooks/useBannedDeletion.ts. What it calls: admin_banned_deletion(),
 * admin_plan_banned_deletion() and admin_change_banned_deletion(), which check the role themselves and
 * write the staff log.
 */
import { z } from 'zod';

import type { Json } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';

/** What staff check before the letter leaves; the same list as for the data copy (S1-E13-10). */
const checkSchema = z.enum(['case_open', 'child_image', 'email_not_confirmed', 'safeguarding']);

/** Why some of the content, or the sign-in address, can't go yet. */
const waitSchema = z.enum([
  'appeal',
  'case',
  'order',
  'notice',
  'evidence',
  'email',
  'safeguarding',
]);

/** The shape admin_banned_deletion() answers; null when this isn't a banned person's deletion. */
const bannedDeletionSchema = z
  .object({
    checks: z.array(checkSchema),
    waits: z.array(waitSchema),
    may_act: z.boolean(),
    is_planned: z.boolean(),
    delete_after: z.string().nullable(),
    letter_sent_at: z.string().nullable(),
    copy_opened_at: z.string().nullable(),
    content_deleted_at: z.string().nullable(),
    completed_at: z.string().nullable(),
  })
  .nullable();

/** Where the deletion stands, for the data request's page. */
export interface BannedDeletion {
  checks: z.infer<typeof checkSchema>[];
  waits: z.infer<typeof waitSchema>[];
  /** False when only safeguarding staff may act, or the request was closed with nothing planned. */
  mayAct: boolean;
  isPlanned: boolean;
  deleteAfter: string | null;
  /** When the letter with the copy link left. */
  letterSentAt: string | null;
  copyOpenedAt: string | null;
  contentDeletedAt: string | null;
  /** When the sign-in address went too, so nothing is left to do. */
  completedAt: string | null;
}

/** One change staff make, each with a note for the staff log. */
export type BannedDeletionChange = 'plan' | 'stop' | 'hurry';

/** The refusals the database names in its hint. */
const hintedFailures = [
  'note',
  'not_banned',
  'safeguarding',
  'case_open',
  'identity_denied',
  'identity_not_checked',
  'already_planned',
  'not_planned',
  'already_deleted',
  'copy_not_opened',
  'request_closed',
] as const;

/** Why a call failed, in words the page can explain. */
export type BannedDeletionFailure = (typeof hintedFailures)[number] | 'not_allowed' | 'unreachable';

/** The error a refused call throws. */
export class BannedDeletionError extends Error {
  constructor(public readonly failure: BannedDeletionFailure) {
    super(`Banned account deletion call failed: ${failure}`);
    this.name = 'BannedDeletionError';
  }
}

/**
 * Turns a database refusal into a reason.
 *
 * @returns the hint when it names one, not_allowed for a role refusal, else unreachable
 */
function failureFrom(error: { code?: string; hint?: string | null }): BannedDeletionFailure {
  const hinted = hintedFailures.find((failure) => failure === error.hint);
  if (hinted !== undefined) return hinted;
  return error.code === '42501' ? 'not_allowed' : 'unreachable';
}

/**
 * Reads the database's answer.
 *
 * @param value - admin_banned_deletion()'s answer
 * @returns the deletion, or null
 * Errors: throws BannedDeletionError('unreachable') when the answer has another shape.
 */
function deletionFrom(value: Json | undefined): BannedDeletion | null {
  const parsed = bannedDeletionSchema.safeParse(value);
  if (!parsed.success) throw new BannedDeletionError('unreachable');
  const row = parsed.data;
  if (row === null) return null;
  return {
    checks: row.checks,
    waits: row.waits,
    mayAct: row.may_act,
    isPlanned: row.is_planned,
    deleteAfter: row.delete_after,
    letterSentAt: row.letter_sent_at,
    copyOpenedAt: row.copy_opened_at,
    contentDeletedAt: row.content_deleted_at,
    completedAt: row.completed_at,
  };
}

/**
 * Reads where the deletion stands.
 *
 * @param requestId - the data request
 * @returns the deletion, or null when the account has no live ban or the switch is off
 * Errors: throws BannedDeletionError.
 */
export async function fetchBannedDeletion(
  client: AppSupabaseClient,
  requestId: string,
): Promise<BannedDeletion | null> {
  const { data, error } = await client.rpc('admin_banned_deletion', {
    target_request_id: requestId,
  });
  if (error !== null) throw new BannedDeletionError(failureFrom(error));
  return deletionFrom(data);
}

/**
 * Plans the deletion, stops it, or lets it happen the next night.
 *
 * @param change - what to do
 * @param note - what staff checked, for the staff log
 * Errors: throws BannedDeletionError.
 */
export async function changeBannedDeletion(
  client: AppSupabaseClient,
  requestId: string,
  change: BannedDeletionChange,
  note: string,
): Promise<void> {
  const target = { target_request_id: requestId, note_text: note };
  const { error } =
    change === 'plan'
      ? await client.rpc('admin_plan_banned_deletion', target)
      : await client.rpc('admin_change_banned_deletion', { ...target, wanted_change: change });
  if (error !== null) throw new BannedDeletionError(failureFrom(error));
}
