/**
 * The staff Guides editor's reads and writes (story GUIDES-4; GUIDES-1 built the database half).
 *
 * Who calls it: hooks/useGuideEditor.ts, on Staff › Guides.
 * What it calls next: the cms_versions table (cms_versions_select_guides_staff lets the Guides
 * area read guide versions), the guide_reviews table (guide_reviews_select_staff) and the
 * admin_*guide* functions, which check the role, write the audit log and refuse a reviewer who
 * wrote the guide. Errors become a WebsiteContentError, so the shared editor feedback reads them.
 */
import type { Json } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';
import { guideContentKinds, type GuideContentKind } from '@/schemas/guides';

import {
  everyCountry,
  WebsiteContentError,
  websiteErrorFrom,
  type ContentVersion,
} from '@/features/website/api/websiteContentStore';

/** Where a guide draft stands in the review (GUIDES-4 criterion 1). */
export type GuideReviewState = 'waiting' | 'approved' | 'sent_back';

/** The review of one draft. */
export interface GuideReview {
  versionId: string;
  state: GuideReviewState;
  /** Who asked for it; never shown, only compared with the signed-in person. */
  askedBy: string;
  /** The note that came with a draft sent back. */
  noteText: string | null;
}

/** One stored guide version, with who last saved it (never shown, only compared). */
export interface GuideVersion extends ContentVersion {
  savedBy: string | null;
}

/** Every guide version in one language, and the reviews of its drafts. */
export interface GuideVersions {
  versions: GuideVersion[];
  reviews: GuideReview[];
}

/** What the editor sends to save a draft. */
export interface GuideDraftInput {
  kind: GuideContentKind;
  entryKey: string;
  languageCode: string;
  content: Json;
  showFrom: string | null;
}

/** A cms_versions row as the table gives it. */
interface GuideVersionRow {
  id: string;
  content_kind: string;
  entry_key: string;
  language_code: string | null;
  content: Json;
  status: string;
  is_removal: boolean;
  show_from: string | null;
  published_at: string | null;
  updated_at: string;
  user_id: string | null;
}

/** The cms_versions columns the editor reads. */
const versionColumns =
  'id, content_kind, entry_key, language_code, content, status, is_removal, show_from, published_at, updated_at, user_id';

/**
 * Shapes one table row for the editor.
 *
 * @param row - the row
 * @returns the version
 */
function versionFromRow(row: GuideVersionRow): GuideVersion {
  return {
    id: row.id,
    kind: row.content_kind as GuideContentKind,
    entryKey: row.entry_key,
    // Guides are shared pages: one per language, every country alike (GUIDES-1).
    marketCode: everyCountry,
    languageCode: row.language_code,
    content: row.content,
    status: row.status === 'draft' ? 'draft' : 'published',
    isRemoval: row.is_removal,
    showFrom: row.show_from,
    showUntil: null,
    publishedAt: row.published_at,
    updatedAt: row.updated_at,
    savedBy: row.user_id,
  };
}

/**
 * Reads the reviews of some drafts.
 *
 * @param client - the shared Supabase client
 * @param draftIds - the drafts' ids
 * @returns their reviews
 * Errors: throws a WebsiteContentError when the read fails.
 */
async function readReviews(client: AppSupabaseClient, draftIds: string[]): Promise<GuideReview[]> {
  if (draftIds.length === 0) return [];
  const { data, error } = await client
    .from('guide_reviews')
    .select('version_id, state, user_id, note_text')
    .in('version_id', draftIds);
  if (error !== null) throw websiteErrorFrom(error);
  return data.map((row) => ({
    versionId: row.version_id,
    state: row.state as GuideReviewState,
    askedBy: row.user_id,
    noteText: row.note_text,
  }));
}

/**
 * Throws the database's error, if there is one.
 *
 * @param error - what the call answered
 */
function throwIfFailed(error: { code?: string; message: string; hint?: string } | null): void {
  if (error !== null) throw websiteErrorFrom(error);
}

/**
 * A function's answer, which is never empty when the call worked.
 *
 * @param data - what the function returned
 * @returns the answer (an id or a day)
 * Errors: throws an unreachable WebsiteContentError when the answer is missing.
 */
function answerOf(data: string | null): string {
  if (data === null) throw new WebsiteContentError('unreachable', 'No answer', [], null);
  return data;
}

/**
 * The editor's calls.
 *
 * @param client - the shared Supabase client
 * @returns the reads and writes
 */
export function guideEditor(client: AppSupabaseClient) {
  return {
    /** Every version of the three guide kinds in one language, newest first, with the reviews. */
    async listVersions(languageCode: string): Promise<GuideVersions> {
      const { data, error } = await client
        .from('cms_versions')
        .select(versionColumns)
        .in('content_kind', [...guideContentKinds])
        .eq('language_code', languageCode)
        .order('updated_at', { ascending: false });
      throwIfFailed(error);
      const versions = (data ?? []).map(versionFromRow);
      const draftIds = versions.filter((version) => version.status === 'draft').map((v) => v.id);
      return { versions, reviews: await readReviews(client, draftIds) };
    },
    /** Saves the draft (and clears an earlier review of it); returns its id. */
    async saveDraft(draft: GuideDraftInput): Promise<string> {
      const { data, error } = await client.rpc('admin_save_guide_draft', {
        content_kind: draft.kind,
        entry_key: draft.entryKey,
        language_code: draft.languageCode,
        new_content: draft.content,
        new_show_from: draft.showFrom ?? undefined,
      });
      throwIfFailed(error);
      return answerOf(data);
    },
    async askReview(versionId: string): Promise<void> {
      const { error } = await client.rpc('admin_request_guide_review', { version_id: versionId });
      throwIfFailed(error);
    },
    /** Approves the draft, or sends it back with a note; never by its author. */
    async review(versionId: string, approved: boolean, note: string): Promise<void> {
      const { error } = await client.rpc('admin_review_guide', {
        version_id: versionId,
        approved,
        review_note: note,
      });
      throwIfFailed(error);
    },
    /** Publishes the draft; returns the day it goes live. Owner and admin only. */
    async publish(versionId: string): Promise<string> {
      const { data, error } = await client.rpc('admin_publish_guide', { version_id: versionId });
      throwIfFailed(error);
      return answerOf(data);
    },
    async unpublish(kind: GuideContentKind, entryKey: string, languageCode: string): Promise<void> {
      const { error } = await client.rpc('admin_unpublish_guide', {
        content_kind: kind,
        entry_key: entryKey,
        language_code: languageCode,
      });
      throwIfFailed(error);
    },
    async restore(versionId: string): Promise<void> {
      const { error } = await client.rpc('admin_restore_guide_version', { version_id: versionId });
      throwIfFailed(error);
    },
  };
}
