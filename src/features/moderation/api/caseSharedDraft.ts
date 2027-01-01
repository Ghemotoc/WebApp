/**
 * The facts of a draft that was shared with first readers and then reported, for the case page
 * (story S1-E3-24): its rating, the day it was shared and how many people have it.
 *
 * The line that names a case doesn't hold them, because the person who reported reads that line
 * too (Vera, PRIVACY, 28 Dec 2026).
 * Who calls it: hooks/useCaseSharedDraft.ts (CaseSharedDraftPanel).
 * What it calls next: admin_case_shared_draft() (…_s1_e3_24_first_readers_reports_and_clean_up.sql),
 * which checks the caller may see the case.
 */
import type { Enums, Json } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';

import { failureFromCode, ModerationError } from './moderationQueue';

/** The facts, as the case page shows them. */
export interface CaseSharedDraft {
  rating: Enums<'story_rating'>;
  sharedAt: string;
  /** A number only: staff never see who the readers are (Nora, SAFETY). */
  peopleCount: number;
}

/**
 * The facts from admin_case_shared_draft()'s JSON.
 *
 * @returns the facts, or null when the case is about something else or the copy is deleted
 */
function caseSharedDraftFrom(data: Json): CaseSharedDraft | null {
  if (data === null || typeof data !== 'object' || Array.isArray(data)) return null;
  return {
    rating: data.rating as Enums<'story_rating'>,
    sharedAt: String(data.shared_at),
    peopleCount: Number(data.people_count),
  };
}

/**
 * Reads the facts of a shared draft case.
 *
 * @param client - the shared Supabase client
 * @param caseId - the case's ID
 * @returns the facts, or null when the case isn't about a shared draft
 * @throws ModerationError when the caller may not see the case or the database can't be reached
 */
export async function fetchCaseSharedDraft(
  client: AppSupabaseClient,
  caseId: string,
): Promise<CaseSharedDraft | null> {
  const { data, error } = await client.rpc('admin_case_shared_draft', { target_case_id: caseId });
  if (error !== null) throw new ModerationError(failureFromCode(error.code));
  return caseSharedDraftFrom(data);
}
