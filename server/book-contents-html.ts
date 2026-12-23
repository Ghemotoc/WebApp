/**
 * A book page's title and contents in the first HTML (bundle SEO-FIX-3; Search Console, 11 Dec
 * 2026).
 *
 * Why it exists: Google had looked at only about 440 of the sitemap's 50,000 addresses, and listed
 * several book pages as "Duplicate, Google chose different canonical". When its crawler first
 * opens a book page at /s/<story>, the page holds only the short story statement (about 300
 * characters), so many book pages look almost the same, and the links to the chapters appear only
 * after the app starts. This file writes the book's title as a heading and its chapters as a
 * numbered list into the app's root as real text, the same contents the book page shows. For a
 * book whose chapters search engines may list (a classic's, GROWTH-2 and GROWTH-4), each chapter
 * is a link, so a crawler finds every chapter from the book page without waiting for the app. A
 * writer's chapters are never links here (Robert, 26 Nov 2026, 19:45 UTC: "the chapters of user
 * generated content should not be crawlable, just the book page").
 * Who calls it: handleSharedLink() in server/link-preview.ts, on Cloudflare (functions/s) and
 * locally (server/pages-functions-plugin.ts), only for an indexable book page.
 * What it calls: the Supabase REST endpoint /rest/v1/rpc/get_story_page with the public anon key,
 * the same read the book page makes for a visitor who isn't signed in.
 * Never logged: the request, the visitor or the book's text (CLAUDE.md rule 12).
 */
import type { DatabaseSettings } from './link-preview.ts';
import { readForPage } from './page-read.ts';

/** One chapter of the book's contents, as get_story_page() lists it for a visitor. */
export interface BookChapter {
  code: string;
  number: number;
  title: string | null;
}

/** The parts of get_story_page()'s answer this file reads. */
interface StoryPageRow {
  unavailable_here?: boolean;
  app_only?: boolean;
  chapters?: { code?: unknown; number?: unknown; title?: unknown }[];
}

/** The most chapters written into the page, so a very long book stays a light page. */
const MOST_CHAPTERS = 500;

/** Chapter codes: 8 lower-case letters or digits (S1-E3-02a). */
const chapterCodePattern = /^[a-z0-9]{8}$/;

/**
 * Keeps one chapter of get_story_page()'s list when it has a usable code and number.
 *
 * @param row - one entry of the answer's chapters
 * @returns the chapter, or null when the entry is malformed
 */
function chapterOf(row: { code?: unknown; number?: unknown; title?: unknown }): BookChapter | null {
  if (typeof row.code !== 'string' || !chapterCodePattern.test(row.code)) return null;
  if (typeof row.number !== 'number') return null;
  const title = typeof row.title === 'string' && row.title.trim() !== '' ? row.title.trim() : null;
  return { code: row.code, number: row.number, title };
}

/**
 * Asks the database for a book's readable chapters, as a visitor who isn't signed in.
 *
 * @param settings - the Supabase address and public anon key
 * @param storySlug - the story's address
 * @returns the chapters in reading order (get_story_page() lists only readable ones), or an empty
 *   list for an unknown story, one hidden in this country or one read only in the app
 * Errors: throws when the database answers with an error or can't be reached.
 */
export async function fetchBookContents(
  settings: DatabaseSettings,
  storySlug: string,
): Promise<BookChapter[]> {
  // Step 1: the same read the book page makes, through Supabase's REST endpoint with the anon key.
  const response = await readForPage(
    settings,
    `${settings.supabaseUrl}/rest/v1/rpc/get_story_page`,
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
  if (!response.ok) throw new Error(`get_story_page answered ${response.status}`);
  // Step 2: no contents where a visitor gets no chapters (COUNTRY-3, GAPS-15).
  const row = (await response.json()) as StoryPageRow | null;
  if (row === null || row.unavailable_here === true || row.app_only === true) return [];
  // Step 3: the chapters with a usable code, in reading order.
  const chapters: BookChapter[] = [];
  for (const entry of row.chapters ?? []) {
    const chapter = chapterOf(entry);
    if (chapter !== null) chapters.push(chapter);
  }
  return chapters;
}

/**
 * Escapes text for HTML.
 *
 * @param text - plain text
 * @returns the text with &, <, >, " and ' escaped
 */
function escaped(text: string): string {
  return text
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');
}

/**
 * One line of the contents: the chapter's title (its number when it has none), as a link when
 * search engines may list the chapter.
 *
 * @param chapter - the chapter
 * @param storySlug - the story's address
 * @param linksChapters - true when the chapters may be listed (a classic's)
 * @returns one <li>
 */
function contentsLine(chapter: BookChapter, storySlug: string, linksChapters: boolean): string {
  const label = escaped(chapter.title ?? String(chapter.number));
  if (!linksChapters) return `<li>${label}</li>`;
  return `<li><a href="/s/${storySlug}/${chapter.code}">${label}</a></li>`;
}

/**
 * Writes a book page's heading and contents as HTML for the app's root.
 *
 * @param book - the book's title, address and language ("" to leave the language out)
 * @param chapters - its readable chapters in reading order
 * @param linksChapters - true to link each chapter (only a book whose chapters may be listed)
 * @returns a <section> with an <h1> and, when there are chapters, an <ol> of at most
 *   MOST_CHAPTERS of them
 */
export function bookContentsHtml(
  book: { title: string; slug: string; languageCode: string },
  chapters: BookChapter[],
  linksChapters: boolean,
): string {
  // Step 1: the contents, at most MOST_CHAPTERS lines.
  const lines = chapters
    .slice(0, MOST_CHAPTERS)
    .map((chapter) => contentsLine(chapter, book.slug, linksChapters));
  const list = lines.length === 0 ? '' : `<ol>${lines.join('')}</ol>`;
  // Step 2: the section, in the book's language.
  const language = /^[a-z]{2,3}(-[A-Za-z0-9]{2,8})*$/.test(book.languageCode)
    ? ` lang="${book.languageCode}"`
    : '';
  return `<section${language}><h1>${escaped(book.title)}</h1>${list}</section>`;
}
