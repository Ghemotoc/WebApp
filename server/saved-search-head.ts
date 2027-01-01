/**
 * The database's answer for a saved-search page, "/discover/poetry/sad" (SAVED-1; Robert,
 * 17 Dec 2026, proposal 4 of the genres and tags doc: every filtered Discover result has a fixed
 * address of its own, a page from one matching story).
 *
 * It asks saved_search_head() (migration …_saved1_saved_search_pages.sql) for the page's filters,
 * their names in every language (S1-E18-02), the listed count and the newest stories, and turns that
 * into the same head every list page has, so server/list-page-head.ts writes its title,
 * description, canonical link, hreflang and first-HTML words with the shared code.
 * Who calls it: fetchListPageHead() in server/list-page-head.ts.
 * What it calls: the Supabase REST endpoint /rest/v1/rpc/saved_search_head with the public anon
 * key, and the shared name builders in src/lib/listFormWords.ts.
 * Never logged: the request or the visitor (CLAUDE.md rule 12).
 */
import englishWriting from '../src/locales/en/writing.json';
import romanianWriting from '../src/locales/ro/writing.json';
import {
  categoryForm,
  genreForm,
  savedSearchHeading,
  savedSearchName,
  type ListPageForm,
  type SavedSearchLabels,
} from '../src/lib/listFormWords.ts';
import { nameInLanguage, namesFrom } from '../src/lib/namesByLanguage.ts';
import type { DatabaseSettings } from './link-preview.ts';
import type { AppPageLanguage } from './app-page-language.ts';
import { readForPage } from './page-read.ts';
import { pageTextsIn } from './page-texts.ts';

/** The shape saved_search_head() answers with. */
interface SavedSearchRow {
  key?: unknown;
  category_slug?: unknown;
  genre_slug?: unknown;
  genre_group?: unknown;
  genre_name_en?: unknown;
  genre_name_ro?: unknown;
  /** The name in the languages besides those two, by code (S1-E18-02). */
  genre_names?: unknown;
  mood_name_en?: unknown;
  mood_name_ro?: unknown;
  mood_names?: unknown;
  story_count?: unknown;
  is_listed?: unknown;
  stories?: { title?: unknown; slug?: unknown; language_code?: unknown }[];
}

/** What a saved-search page's head carries beyond its key. */
export interface SavedSearchAnswer {
  /** The address after "/discover/" in its one order ("poetry/sad"). */
  key: string;
  /** The labels in their one order ("Poetry · Sad"): the page's short name (SEO-PASS-1 moved the screen's heading to searchName). */
  heading: string;
  /** The name for search results ("Sad poems and verse"). */
  searchName: string;
  form: ListPageForm;
  storyCount: number;
  isListed: boolean;
  stories: { title: string; slug: string; languageCode?: string }[];
}

/**
 * A text from the answer, or null.
 *
 * @param value - one field of the answer
 * @returns the text, or null when it is missing or empty
 */
function textOrNull(value: unknown): string | null {
  return typeof value === 'string' && value !== '' ? value : null;
}

/**
 * A genre's or mood's name in the page's language.
 *
 * @param language - the page's language
 * @param english - its English name, from the answer
 * @param romanian - its Romanian name
 * @param others - its names in the other languages, by code
 * @returns the name, the English one when the language has none yet; null when the page has no
 *   such filter
 */
function labelNameIn(
  language: AppPageLanguage,
  english: unknown,
  romanian: unknown,
  others: unknown,
): string | null {
  const en = textOrNull(english);
  const ro = textOrNull(romanian);
  if (en === null || ro === null) return language === 'ro' ? ro : en;
  return nameInLanguage({ ...namesFrom(others), en, ro }, language);
}

/**
 * The page's labels in its language: the form's name from the writing locale file, the genre's
 * and mood's from the database.
 *
 * @param row - the database's answer
 * @param language - the page's language
 * @returns the labels and the form
 */
function labelsOf(row: SavedSearchRow, language: AppPageLanguage): SavedSearchLabels {
  const categorySlug = textOrNull(row.category_slug);
  const categoryNames: Record<string, string> = pageTextsIn(language, 'writing', {
    en: englishWriting,
    ro: romanianWriting,
  }).categories;
  // Step 1: the form from the category, else the genre's group, else "any".
  let form: ListPageForm = 'any';
  if (categorySlug !== null) form = categoryForm(categorySlug);
  else if (textOrNull(row.genre_group) !== null) form = genreForm(textOrNull(row.genre_group));
  // Step 2: each name in the page's language.
  return {
    categoryName: categorySlug === null ? null : (categoryNames[categorySlug] ?? categorySlug),
    genreSlug: textOrNull(row.genre_slug),
    genreName: labelNameIn(language, row.genre_name_en, row.genre_name_ro, row.genre_names),
    moodName: labelNameIn(language, row.mood_name_en, row.mood_name_ro, row.mood_names),
    form,
  };
}

/**
 * Asks the database what a saved-search page may say.
 *
 * @param settings - the Supabase address and public anon key
 * @param key - the address after "/discover/" as the request spells it ("poetry/sad")
 * @param language - the page's language
 * @returns the answer, or null when the address is no saved search
 * Errors: throws when the database answers with an error or can't be reached.
 */
export async function fetchSavedSearchAnswer(
  settings: DatabaseSettings,
  key: string,
  language: AppPageLanguage,
): Promise<SavedSearchAnswer | null> {
  // Step 1: the public read, as a visitor (the anon key).
  const response = await readForPage(
    settings,
    `${settings.supabaseUrl}/rest/v1/rpc/saved_search_head`,
    {
      method: 'POST',
      headers: {
        apikey: settings.anonKey,
        Authorization: `Bearer ${settings.anonKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ list_key: key }),
    },
  );
  if (!response.ok) throw new Error(`saved_search_head answered ${response.status}`);
  // Step 2: no such saved search has no head.
  const row = (await response.json()) as SavedSearchRow | null;
  const canonicalKey = row === null ? null : textOrNull(row.key);
  if (row === null || canonicalKey === null) return null;
  // Step 3: the names, the count and the well-formed stories.
  const labels = labelsOf(row, language);
  return {
    key: canonicalKey,
    heading: savedSearchHeading(labels),
    searchName: savedSearchName(labels, language),
    form: labels.form,
    storyCount: typeof row.story_count === 'number' ? row.story_count : 0,
    isListed: row.is_listed === true,
    stories: (row.stories ?? []).flatMap((story) =>
      typeof story.title === 'string' && typeof story.slug === 'string'
        ? [
            {
              title: story.title,
              slug: story.slug,
              // S1-E18-53: a summary names only stories in its own language.
              languageCode: textOrNull(story.language_code) ?? undefined,
            },
          ]
        : [],
    ),
  };
}
