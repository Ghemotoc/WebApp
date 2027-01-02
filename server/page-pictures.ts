/**
 * The link pictures of the app's own pages, which are drawn beforehand (S1-E18-65): Read, Classics,
 * Together, the prompts, the names, Spaces, Help and Contact. Each page has one for each language.
 *
 * The pictures are files in public/link-previews/pages/. server/page-pictures.json lists them;
 * scripts/link-cards/draw-page-pictures.ts writes both, and page-pictures.test.ts fails when a page's
 * words changed and its picture didn't.
 * Who calls it: the heads of those pages (app-page-head.ts, prompts-head.ts, names-head.ts and
 * help-home-head.ts) through website-head.ts, and join-head.ts. What it calls: nothing.
 */
import type { InterfaceLanguage } from '../src/schemas/interfaceLanguages';
import pictures from './page-pictures.json';

/** The pages with such a picture. */
export type PageWithPicture =
  /** Any page without a picture of its own: the site's headline. */
  | 'general'
  | 'discover'
  | 'classics'
  | 'forums'
  | 'spaces'
  | 'contact'
  | 'prompts'
  | 'earlierPrompts'
  | 'storyPrompts'
  | 'poemPrompts'
  | 'playPrompts'
  | 'firstNames'
  | 'lastNames'
  | 'help';

/** Each page's file and its text for screen readers, by language. */
export type PagePictures = Record<
  PageWithPicture,
  Record<InterfaceLanguage, { file: string; alt: string }>
>;

/**
 * A page's picture.
 *
 * @param page - the page
 * @param language - the language of its words
 * @param site - the site's name, for the text, and its address
 * @returns the picture in that language, else in English
 */
export function pagePicture(
  page: PageWithPicture,
  language: string,
  site: { siteName: string; origin: string },
): { url: string; alt: string } {
  const ofPage: Partial<Record<string, { file: string; alt: string }>> = pictures[page];
  const picture = ofPage[language] ?? pictures[page].en;
  return {
    url: `${site.origin}/link-previews/pages/${picture.file}`,
    alt: picture.alt.replaceAll('{{site}}', site.siteName),
  };
}
