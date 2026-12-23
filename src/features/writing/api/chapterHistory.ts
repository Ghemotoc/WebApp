/**
 * A chapter's History (NEWLOOK-7b, board D20): the earlier versions the editor lists, the words
 * of one of them, and "Restore this version".
 *
 * Who calls it: hooks/useChapterHistory.ts, and hooks/useConflictChoices.ts for the version a
 * writer doesn't pick (S1-E3-16). What it calls next: Supabase.
 * - The list: my_chapter_versions(chapter_code) → {outcome: ok, versions: [{id, created_at,
 *   reason, word_count}]} | {outcome: not_found}, the writer's own chapter, the last 90 days.
 * - One version's words, and its boxes in a recipe or a how-to guide (S1-E3-18): the
 *   chapter_revisions row, through its policy
 *   chapter_revisions_select_own (a writer reads only their own versions).
 * - Restore: restore_chapter_version(version_id, expected_version) answers
 *   {status: saved, version, saved_at, word_count, body, layout_fields} | conflict | not_active |
 *   not_found | no_boxes; the draft as it was is kept as a version first, and readers see the
 *   words only after Publish.
 * - The version a writer doesn't pick after a change on another device:
 *   keep_unpicked_chapter_version(chapter_code, title, body, boxes) puts it in History, once.
 * The other versions are written by the database itself (keep_chapter_autosave, publish_chapter and
 * the rest); see supabase/migrations/20270205101012_newlook_7b_chapter_history.sql.
 */
import type { Database, Json } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';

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
  /** A recipe's or a guide's boxes; null in a written chapter and before S1-E3-18. */
  layoutFields: unknown;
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
 * Reads one version's title, words and boxes.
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
    .select('id, title, body, layout_fields')
    .eq('id', versionId)
    .maybeSingle();
  if (error !== null) throw new Error(`Could not read the version: ${error.message}`);
  if (data === null) return null;
  return { id: data.id, title: data.title, body: data.body, layoutFields: data.layout_fields };
}

/** Why a restore changed nothing; no_boxes: a recipe's or a guide's version without its boxes. */
const restoreRefusals = ['conflict', 'not_active', 'not_found', 'no_boxes'] as const;

/** What a restore answers. */
export type RestoreResult =
  | {
      status: 'saved';
      version: number;
      wordCount: number;
      /** The words now in the draft: the version's, without the pictures deleted since then. */
      body: string;
      /** The boxes now in the draft, in a recipe or a guide; else null. */
      layoutFields: unknown;
    }
  | { status: (typeof restoreRefusals)[number] };

/** The JSON shape restore_chapter_version() answers. */
interface RestoreAnswer {
  status?: string;
  version?: number;
  word_count?: number;
  body?: string;
  layout_fields?: Json;
}

/**
 * Reads restore_chapter_version()'s answer.
 *
 * @param data - the JSON answer
 * @returns the result
 * Errors: throws on an answer the editor doesn't know.
 */
export function toRestoreResult(data: unknown): RestoreResult {
  const answer = (data ?? {}) as RestoreAnswer;
  const { status, version, body } = answer;
  const refusal = restoreRefusals.find((name) => name === status);
  if (refusal !== undefined) return { status: refusal };
  if (status === 'saved' && typeof version === 'number' && typeof body === 'string') {
    const wordCount = answer.word_count ?? 0;
    return { status, version, wordCount, body, layoutFields: answer.layout_fields ?? null };
  }
  // Only the status: the answer can hold the writer's words, which never go in an error.
  throw new Error(`Unexpected answer from restore_chapter_version: ${String(status)}`);
}

/**
 * Puts a version's words back in the draft, and in a recipe or a guide its boxes ("Restore this
 * version").
 *
 * @param client - the shared Supabase client
 * @param versionId - the version to bring back
 * @param expectedVersion - the draft_version the screen's text is based on, so a save from
 *   another device in between turns into a conflict instead of being lost
 * @returns saved (with the new draft version and what the draft holds now), conflict, not_active,
 *   not_found or no_boxes
 * Errors: throws with Supabase's message when the database can't be reached.
 */
export async function restoreChapterVersion(
  client: AppSupabaseClient,
  versionId: string,
  expectedVersion: number,
): Promise<RestoreResult> {
  const { data, error } = await client.rpc('restore_chapter_version', {
    version_id: versionId,
    expected_version: expectedVersion,
  });
  if (error !== null) throw new Error(`Could not restore the version: ${error.message}`);
  return toRestoreResult(data);
}

/** A chapter's title and words (Markdown), with the boxes of a recipe or a guide. */
export interface ChapterWords {
  title: string;
  body: string;
  /** Null in a written chapter. */
  layoutFields: Json;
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
    ...(unpicked === null
      ? {}
      : {
          unpicked_title: unpicked.title,
          unpicked_body: unpicked.body,
          unpicked_fields: unpicked.layoutFields,
        }),
  });
  if (error !== null) throw new Error(`Could not keep the other version: ${error.message}`);
  const answer = (data ?? {}) as { status?: string };
  return keptStatuses.has(answer.status ?? '');
}
