/**
 * The parts every kind of page link shares (S1-E5-35): what a link is, how an address keeps its
 * language, and the links of one story on a card.
 *
 * Who calls it: server/page-links.ts and the files beside it (story-links.ts, guide-links.ts) and
 * server/landing-words.ts. What it calls: the lists of pages that exist in several languages.
 */
import { isAppPagePath } from '../src/lib/appPageLanguages.ts';
import { isWebsitePagePath, pathAtPlace } from '../src/lib/websitePlace.ts';

/** One link: its address and its words. */
export interface PageLink {
  href: string;
  text: string;
}

/** The answers the page's reads gave, by request (src/lib/startDataFormat.ts). */
export type PageAnswers = Record<string, unknown>;

/**
 * A page's address in a language, as the app's own links write it (useWebsiteLink()).
 *
 * @param language - the language of the page the link is on
 * @param path - the plain address ("/discover/c/poetry?page=2")
 * @returns the address with the language in front, or the plain one for a page without a copy in it
 */
export function localPath(language: string, path: string): string {
  const pathOnly = path.split(/[?#]/)[0] ?? path;
  const hasCopy = isWebsitePagePath(path) || isAppPagePath(pathOnly);
  return hasCopy ? pathAtPlace({ country: '', language }, path) : path;
}

/** One story as the database lists it on a card; only the parts a link needs. */
export interface StoryRow {
  slug?: unknown;
  title?: unknown;
  writer?: { handle?: unknown; display_name?: unknown; classic_author?: { slug?: unknown } | null };
}

/**
 * One story's links: the story, and its writer when that is a classic writer with a page.
 *
 * @param story - the story's row
 * @param language - the page's language
 * @returns one or two links; none for a row without a title or an address
 */
export function storyLinks(story: StoryRow, language: string): PageLink[] {
  if (typeof story.slug !== 'string' || typeof story.title !== 'string') return [];
  const links = [{ href: `/s/${encodeURIComponent(story.slug)}`, text: story.title }];
  const authorSlug = story.writer?.classic_author?.slug;
  const authorName = story.writer?.display_name;
  if (typeof authorSlug === 'string' && typeof authorName === 'string') {
    links.push({
      href: localPath(language, `/authors/${encodeURIComponent(authorSlug)}`),
      text: authorName,
    });
  }
  return links;
}
