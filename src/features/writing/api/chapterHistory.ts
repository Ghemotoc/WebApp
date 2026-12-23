/**
 * A chapter's History (NEWLOOK-7b, board D20): the earlier versions the editor lists, the words
 * of one of them, and "Restore this version".
 *
 * Who calls it: hooks/useChapterHistory.ts, and hooks/useConflictChoices.ts for the version a
 * writer doesn't pick (S1-E3-16). What it calls next: Supabase.
 * - The list: my_chapter_versions(chapter_code) → {outcome: ok, versions: [{id, created_at,
 *   reason, word_count}]} | {outcome: not_found}, the writer's own chapter, the last 90 days.
 * - One version's words: the chapter_revisions row, through its policy
 *   chapter_revisions_select_own (a writer reads only their own versions).
 * - Restore: restore_chapter_version(version_id, expected_version) answers like a save
 *   ({status: saved, version, saved_at, word_count} | conflict | not_active | not_found); the
 *   draft as it was is kept as a version first, and readers see the words only after Publish.
 * - The version a writer doesn't pick after a change on another device:
 *   keep_unpicked_chapter_version(chapter_code, title, body) puts it in History, once.
 * The other versions are written by the database itself (keep_chapter_autosave, publish_chapter and
 * the rest); see supabase/migrations/20270205101012_newlook_7b_chapter_history.sql.
 */
import type { Database } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';

import { toSaveDraftResult, type SaveDraftResult } from './chapters';

/** Why a version was kept: an autosave, a publish, an update of the published text, a restore. */
export type VersionReason = Database['public']['Enums']['revision_reason'];

/** One row of History's list ("Yesterday, 21:40 · Published"). */
export interface ChapterVersionSummary {
  id: string;
  createdAt: string;
  reason: VersionReason;
  wordCount: number;
}

/** One version's own words. */
export interface ChapterVersionText {
  id: string;
  title: string;
  /** The chapter's Markdown, as the editor saves it. */
  body: string;
}

/** The JSON shape my_chapter_versions() answers. */
interface VersionsAnswer {
  outcome?: string;
  versions?: { id: string; created_at: string; reason: VersionReason; word_count: number }[];
}

/**
 * Reads the versions of the writer's own chapter, newest first.
 *
 * @param client - the shared Supabase client
 * @param chapterCode - the chapter's 8-character address part
 * @returns the versions, or null when the chapter isn't the writer's (or is gone)
 * Errors: throws with Supabase's message when the database can't be reached.
 */
export async function fetchChapterVersions(
  client: AppSupabaseClient,
  chapterCode: string,
): Promise<ChapterVersionSummary[] | null> {
  const { data, error } = await client.rpc('my_chapter_versions', { chapter_code: chapterCode });
  if (error !== null) throw new Error(`Could not read the chapter's history: ${error.message}`);
  const answer = (data ?? {}) as VersionsAnswer;
  if (answer.outcome !== 'ok') return null;
  return (answer.versions ?? []).map((version) => ({
    id: version.id,
    createdAt: version.created_at,
    reason: version.reason,
    wordCount: version.word_count,
  }));
}

/**
 * Reads one version's title and words.
 *
 * @param client - the shared Supabase client
 * @param versionId - the version's ID from the list
 * @returns the version, or null when it is gone (purged after 90 days) or not the writer's
 * Errors: throws with Supabase's message when the database can't be reached.
 */
export async function fetchChapterVersionText(
  client: AppSupabaseClient,
  versionId: string,
): Promise<ChapterVersionText | null> {
  const { data, error } = await client
    .from('chapter_revisions')
    .select('id, title, body')
    .eq('id', versionId)
    .maybeSingle();
  if (error !== null) throw new Error(`Could not read the version: ${error.message}`);
  return data;
}

/**
 * Puts a version's words back in the draft ("Restore this version").
 *
 * @param client - the shared Supabase client
 * @param versionId - the version to bring back
 * @param expectedVersion - the draft_version the screen's text is based on, so a save from
 *   another device in between turns into a conflict instead of being lost
 * @returns the save's answer: saved (with the new version), conflict, not_active or not_found
 * Errors: throws with Supabase's message when the database can't be reached.
 */
export async function restoreChapterVersion(
  client: AppSupabaseClient,
  versionId: string,
  expectedVersion: number,
): Promise<SaveDraftResult> {
  const { data, error } = await client.rpc('restore_chapter_version', {
    version_id: versionId,
    expected_version: expectedVersion,
  });
  if (error !== null) throw new Error(`Could not restore the version: ${error.message}`);
  return toSaveDraftResult(data);
}

/** A chapter's title and words (Markdown). */
export interface ChapterWords {
  title: string;
  body: string;
}

/** The answers after which the losing version is safe, or there was nothing to lose. */
const keptStatuses = new Set(['kept', 'already_kept', 'nothing_to_keep']);

/**
 * Puts the version the writer didn't pick in History, before the pick is applied (S1-E3-16).
 *
 * @param client - the shared Supabase client
 * @param chapterCode - the chapter's 8-character address part
 * @param unpicked - this device's words when the other version wins; null when this device's
 *   text wins, so the database keeps the draft it holds
 * @returns true when nothing is lost by the pick; false when the account can't write or the
 *   chapter is gone, so the pick must not be applied
 * Errors: throws with Supabase's message when the database can't be reached or refuses the words
 *   (a rule of the text, the hourly limit).
 */
export async function keepUnpickedVersion(
  client: AppSupabaseClient,
  chapterCode: string,
  unpicked: ChapterWords | null,
): Promise<boolean> {
  const { data, error } = await client.rpc('keep_unpicked_chapter_version', {
    chapter_code: chapterCode,
    ...(unpicked === null ? {} : { unpicked_title: unpicked.title, unpicked_body: unpicked.body }),
  });
  if (error !== null) throw new Error(`Could not keep the other version: ${error.message}`);
  const answer = (data ?? {}) as { status?: string };
  return keptStatuses.has(answer.status ?? '');
}
