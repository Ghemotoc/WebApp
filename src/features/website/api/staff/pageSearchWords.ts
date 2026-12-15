/**
 * Staff › Website › Search and sharing, "Page titles and descriptions": read and change the search
 * title and description staff write for a public page without an editor of its own (bundle
 * SEO-META-1; Robert, 15 Dec 2026: an editable Meta Title and Meta Description for every page).
 *
 * Who calls it: hooks/usePageSearchWords.ts.
 * What it calls next: admin_page_search_overrides() and admin_set_page_search_override(), which
 * check the owner or admin role and write the audit log in the same transaction.
 */
import type { AppSupabaseClient } from '@/lib/supabase';

/** The longest words the database takes (the same as the editors' box, pageSearchLimits). */
export const pageSearchWordLimits = { title: 70, description: 200 } as const;

/** The lengths search results show best (Robert, 15 Dec 2026: title 50 to 60, description about 150 to 160). */
export const pageSearchWordAims = {
  title: { shortest: 50, longest: 60 },
  description: { shortest: 150, longest: 160 },
} as const;

/** One page's saved words in one language. */
export interface SavedPageSearchWords {
  /** The address in its saved form ("/discover", "/discover/g/fantasy"). */
  path: string;
  language: string;
  title: string;
  description: string;
  /** The username of the admin who saved them, or null if the account is gone. */
  setBy: string | null;
}

/** Why a change failed, for the page's message. */
export type PageSearchWordsFailure =
  | 'not_allowed'
  | 'not_normalised'
  | 'has_editor'
  | 'no_language'
  | 'title_too_long'
  | 'description_too_long'
  | 'unreachable';

/** A failed read or change, with the word the page shows. */
export class PageSearchWordsError extends Error {
  readonly failure: PageSearchWordsFailure;

  constructor(failure: PageSearchWordsFailure, message: string) {
    super(message);
    this.failure = failure;
  }
}

/** The hints admin_set_page_search_override() raises, each with its own message on the page. */
const knownHints: readonly PageSearchWordsFailure[] = [
  'not_normalised',
  'has_editor',
  'no_language',
  'title_too_long',
  'description_too_long',
];

/**
 * Turns a database error into a failure the page can word.
 *
 * @param error - the error Supabase answered
 * @returns the matching PageSearchWordsError
 */
function pageSearchErrorFrom(error: { code?: string; message: string; hint?: string }) {
  if (error.code === '42501') return new PageSearchWordsError('not_allowed', error.message);
  const hinted = knownHints.find((hint) => hint === error.hint);
  if (hinted !== undefined) return new PageSearchWordsError(hinted, error.message);
  return new PageSearchWordsError('unreachable', error.message);
}

/**
 * Reads one row of the staff list into its typed shape, or null for a row it can't read.
 *
 * @param row - one element of admin_page_search_overrides()
 * @returns the words, or null
 */
function savedWordsFrom(row: unknown): SavedPageSearchWords | null {
  if (typeof row !== 'object' || row === null) return null;
  const value = row as Record<string, unknown>;
  if (typeof value.path !== 'string' || typeof value.language !== 'string') return null;
  return {
    path: value.path,
    language: value.language,
    title: typeof value.title === 'string' ? value.title : '',
    description: typeof value.description === 'string' ? value.description : '',
    setBy: typeof value.set_by === 'string' ? value.set_by : null,
  };
}

/**
 * Reads every saved page's words.
 *
 * @param client - the signed-in Supabase client
 * @returns the words, by address and language
 * @throws PageSearchWordsError when the read is refused or fails
 */
export async function fetchPageSearchWords(
  client: AppSupabaseClient,
): Promise<SavedPageSearchWords[]> {
  const { data, error } = await client.rpc('admin_page_search_overrides');
  if (error !== null) throw pageSearchErrorFrom(error);
  const rows = Array.isArray(data) ? data : [];
  return rows.map(savedWordsFrom).filter((row): row is SavedPageSearchWords => row !== null);
}

/** What one save changes: a page's words in one language; empty fields keep the automatic ones. */
export interface PageSearchWordsChange {
  path: string;
  language: string;
  title: string;
  description: string;
}

/**
 * Writes, changes or clears a page's words in one language.
 *
 * @param client - the signed-in Supabase client
 * @param change - the address, the language and the two fields ('' keeps the automatic words)
 * @throws PageSearchWordsError when refused
 */
export async function savePageSearchWords(
  client: AppSupabaseClient,
  change: PageSearchWordsChange,
): Promise<void> {
  const { error } = await client.rpc('admin_set_page_search_override', {
    page_path: change.path,
    words_language: change.language,
    new_title: change.title,
    new_description: change.description,
  });
  if (error !== null) throw pageSearchErrorFrom(error);
}
