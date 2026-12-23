/**
 * A classic chapter's text in the first HTML (bundle SEO-FIX-2; Search Console, 4 Dec 2026).
 *
 * Why it exists: Google listed 29 classic chapters as "Crawled - currently not indexed". When its
 * crawler first opens a chapter at /s/<story>/<chapter>, the page holds only the short story
 * statement; the chapter's text appears only after the app starts and asks get_chapter(). To a
 * crawler that reads the first HTML (Bing's, most AI crawlers, and Google's first pass) the page
 * looks almost empty. A classic's chapters are meant to be found (GROWTH-2, Robert, 26 Nov 2026,
 * 15:11 UTC: "classics chapters readable signed out, indexable"; GROWTH-4, 19:45 UTC: "Only the
 * classics all chapters can be indexable"), so this file writes the chapter's heading and
 * paragraphs into the app's root as real text. The app replaces them with the same words when it
 * starts; it is never hidden text.
 * Only for an indexable chapter: server/link-preview.ts calls it only when isIndexable() says the
 * chapter may be listed (a classic's chapter, read whole, not hidden in any country). A writer's
 * chapter, an 18+ one, a teaser and an app-only chapter never get here.
 * Who calls it: handleSharedLink() in server/link-preview.ts, on Cloudflare (functions/s) and
 * locally (server/pages-functions-plugin.ts).
 * What it calls: the Supabase REST endpoint /rest/v1/rpc/get_chapter with the public anon key,
 * the same read the reader makes for a visitor, and chapterBlocks() for the paragraphs.
 * Never logged: the request, the visitor or the chapter's text (CLAUDE.md rule 12).
 */
import { chapterBlocks } from '../src/lib/chapter-blocks.ts';
import type { DatabaseSettings } from './link-preview.ts';
import { readForPage } from './page-read.ts';

/** The parts of get_chapter()'s answer this file reads. */
interface ChapterTextRow {
  body?: string | null;
  is_teaser?: boolean;
  app_only?: boolean;
  /** S1-E10-15: what a visitor is asked first; while it is set there is no text. */
  adult_gate?: string | null;
  needs_adult_answer?: boolean;
  missing_translation?: boolean;
}

/** The most characters of text written into the page, so a very long chapter stays a light page. */
const LONGEST_TEXT = 60_000;

/**
 * Asks the database for a chapter's whole text, as a visitor who isn't signed in.
 *
 * @param settings - the Supabase address and public anon key
 * @param address - the story's and chapter's codes
 * @returns the chapter's Markdown, or null when a visitor gets no whole text (a teaser, an
 *   app-only or 18+ chapter, a missing translation, an unknown chapter)
 * Errors: throws when the database answers with an error or can't be reached.
 */
export async function fetchChapterBody(
  settings: DatabaseSettings,
  address: { storySlug: string; chapterCode: string },
): Promise<string | null> {
  // Step 1: the same read the reader makes, through Supabase's REST endpoint with the anon key.
  const response = await readForPage(settings, `${settings.supabaseUrl}/rest/v1/rpc/get_chapter`, {
    method: 'POST',
    headers: {
      apikey: settings.anonKey,
      Authorization: `Bearer ${settings.anonKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ story_slug: address.storySlug, chapter_code: address.chapterCode }),
  });
  if (!response.ok) throw new Error(`get_chapter answered ${response.status}`);
  // Step 2: only a whole text a visitor may read.
  const row = (await response.json()) as ChapterTextRow | null;
  if (row === null || typeof row.body !== 'string') return null;
  const isWhole =
    row.is_teaser !== true &&
    row.app_only !== true &&
    row.needs_adult_answer !== true &&
    (row.adult_gate ?? null) === null &&
    row.missing_translation !== true;
  return isWhole ? row.body : null;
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
 * Turns one block of the chapter's Markdown subset (ADR 0005) into plain lines: pictures and
 * music or video cards go (they are pictures, not words), a link keeps its text, the formatting
 * marks and Markdown's backslash escapes go. A poem's line breaks stay.
 *
 * @param block - one block's Markdown
 * @returns its lines of plain text, without empty ones
 */
export function plainLinesOf(block: string): string[] {
  // Step 1: a picture or card ("![alt](picture:…)", "![title](embed:…)") has no words to read.
  const withoutPictures = block.replace(/!\[(?:[^\]\\]|\\.)*\]\([^)]*\)/g, '');
  // Step 2: a link keeps only its text.
  const withoutLinks = withoutPictures.replace(/\[([^\]]*)\]\([^)]*\)/g, '$1');
  // Step 3: line by line, the marks at a line's start (headings, quotes, lists) and the bold,
  // italic and code marks go; "\*" becomes "*".
  return withoutLinks
    .split('\n')
    .map((line) =>
      line
        .replace(/^\s{0,3}(#{1,6}|>|[-*+]|\d+\.)\s+/, '')
        .replace(/(?<!\\)[*_`~]/g, '')
        .replace(/\\([\\`*_{}[\]()#+\-.!~>|])/g, '$1')
        .trim(),
    )
    .filter((line) => line !== '');
}

/**
 * Writes a chapter's heading and text as HTML for the app's root.
 *
 * @param heading - the story's title and the chapter's title, as the page's title shows them
 * @param markdown - the chapter's text
 * @param languageCode - the book's language, for the article's lang attribute ("" to leave it out)
 * @returns an <article> with an <h1> and one <p> per block (a poem's lines kept with <br>), cut
 *   after about LONGEST_TEXT characters at a block's end; an empty text when there are no words
 */
export function chapterTextHtml(heading: string, markdown: string, languageCode: string): string {
  // Step 1: the paragraphs, until the page has enough text.
  const paragraphs: string[] = [];
  let length = 0;
  for (const block of chapterBlocks(markdown)) {
    if (length >= LONGEST_TEXT) break;
    const lines = plainLinesOf(block.text);
    if (lines.length === 0) continue;
    length += lines.join(' ').length;
    paragraphs.push(`<p>${lines.map(escaped).join('<br>')}</p>`);
  }
  if (paragraphs.length === 0) return '';
  // Step 2: the article, in the book's language.
  const language = /^[a-z]{2,3}(-[A-Za-z0-9]{2,8})*$/.test(languageCode)
    ? ` lang="${languageCode}"`
    : '';
  return `<article${language}><h1>${escaped(heading)}</h1>${paragraphs.join('')}</article>`;
}
