/**
 * "More like this" in a story page's first HTML (SEO-PASS-1, 18 Dec 2026): the links the story
 * page shows under its tags (MORELINKS-1, StoryMoreLinks), written into the app's root as real
 * links, so a crawler reaches every list a story belongs to without waiting for the app.
 *
 * Why: internal links tell search engines which pages matter and what they are about (Enge,
 * Spencer and Stricchiola, 2023); until now these links appeared only once the app had started.
 * Who calls it: indexableMoreLinks() in server/link-preview.ts through the host's findMoreLinks,
 * on Cloudflare (functions/s) and locally (server/pages-functions-plugin.ts), only for a book page
 * search engines may list. What it calls: the public story_list_links() (MORELINKS-1), then
 * saved_search_head() through fetchSavedSearchAnswer() for each page's name, both with the anon key.
 * Never logged: the request or the visitor (CLAUDE.md rule 12).
 */
import englishReading from '../src/locales/en/reading.json';
import romanianReading from '../src/locales/ro/reading.json';
import { repeatsShorterSearch } from '../src/lib/savedSearch.ts';
import { appPagePathIn, type AppPageLanguage } from './app-page-language.ts';
import { escapeHtml, type DatabaseSettings } from './link-preview.ts';
import { readForPage } from './page-read.ts';
import { pageTextsIn } from './page-texts.ts';
import { fetchSavedSearchAnswer } from './saved-search-head.ts';

/** One "More like this" link: its address in the page's language and its search name. */
export interface MoreLink {
  path: string;
  name: string;
}

/** One row of story_list_links(). */
interface ListLinkRow {
  category_slug?: unknown;
  genre_slug?: unknown;
  mood_slug?: unknown;
}

/**
 * A slug from the answer, or null.
 *
 * @param value - one field of a row
 * @returns the slug, or null when it is missing or empty
 */
function textOrNull(value: unknown): string | null {
  return typeof value === 'string' && value !== '' ? value : null;
}

/**
 * The saved-search key of one row: its slugs in their one order ("poetry/sad").
 *
 * @param row - one row of story_list_links()
 * @returns the key, or null when the row has no form or repeats a shorter page (S1-E5-44)
 */
function keyOf(row: ListLinkRow): string | null {
  // Step 1: "plays/plays/sad" is "plays/sad" again, under the same name.
  const filters = {
    categorySlug: textOrNull(row.category_slug),
    genreSlug: textOrNull(row.genre_slug),
    moodSlug: textOrNull(row.mood_slug),
  };
  if (repeatsShorterSearch(filters)) return null;
  // Step 2: the slugs in their one order.
  const parts = [filters.categorySlug, filters.genreSlug, filters.moodSlug].filter(
    (part) => part !== null,
  );
  return filters.categorySlug !== null && parts.length >= 2 ? parts.join('/') : null;
}

/**
 * Asks the database which listed pages a story belongs to, and names each one.
 *
 * @param settings - the Supabase address and public anon key
 * @param storySlug - the story's address
 * @param language - the language the links open in
 * @returns the links in the order story_list_links() gives them; none for a story search engines
 *   may not list
 * Errors: throws when the database answers with an error or can't be reached.
 */
export async function fetchStoryMoreLinks(
  settings: DatabaseSettings,
  storySlug: string,
  language: AppPageLanguage,
): Promise<MoreLink[]> {
  // Step 1: the pages, as a visitor (the anon key).
  const response = await readForPage(
    settings,
    `${settings.supabaseUrl}/rest/v1/rpc/story_list_links`,
    {
      method: 'POST',
      headers: {
        apikey: settings.anonKey,
        Authorization: `Bearer ${settings.anonKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ story_slug: storySlug }),
    },
  );
  if (!response.ok) throw new Error(`story_list_links answered ${response.status}`);
  const rows = ((await response.json()) as ListLinkRow[] | null) ?? [];
  const keys = rows.map(keyOf).filter((key): key is string => key !== null);
  // Step 2: each page's name, read together, so the page waits for one round trip.
  const answers = await Promise.all(
    keys.map((key) => fetchSavedSearchAnswer(settings, key, language)),
  );
  return answers.flatMap((answer) =>
    answer === null || !answer.isListed
      ? []
      : [{ path: appPagePathIn(language, `/discover/${answer.key}`), name: answer.searchName }],
  );
}

/**
 * The links as HTML for the app's root: a heading and a list.
 *
 * @param links - the links
 * @param language - their language, for the heading
 * @returns the HTML, or an empty text when there is no link
 */
export function moreLinksHtml(links: MoreLink[], language: AppPageLanguage): string {
  if (links.length === 0) return '';
  const heading = pageTextsIn(language, 'reading', {
    en: { storyPage: englishReading.storyPage },
    ro: { storyPage: romanianReading.storyPage },
  }).storyPage.moreLikeThis;
  const items = links
    .map((link) => `<li><a href="${escapeHtml(link.path)}">${escapeHtml(link.name)}</a></li>`)
    .join('');
  return `<h2>${escapeHtml(heading)}</h2><ul>${items}</ul>`;
}
