/**
 * The title of a later part of a story list: "Poetry · Page 3" (S1-E5-35, 26 Dec 2026).
 *
 * Why: each part of a list has an address of its own, and two addresses with the same title look
 * like copies in search. The screen's own tab title says the same (StoryListPage).
 * Who calls it: server/shelf-list-head.ts and server/list-page-head.ts.
 * What it calls: the locale files through server/page-texts.ts.
 */
import englishPageNumbers from '../src/locales/en/pageNumbers.json';
import romanianPageNumbers from '../src/locales/ro/pageNumbers.json';
import { pageTextsIn } from './page-texts.ts';

/**
 * A list's title with the number of its part.
 *
 * @param title - the list's title
 * @param part - the part the address names, 1 for the first
 * @param language - the page's language
 * @returns the title alone for the first part, else with "Page <number>" behind it
 */
export function titleOfListPart(title: string, part: number, language: string): string {
  if (part === 1) return title;
  const words = pageTextsIn(language, 'pageNumbers', {
    en: englishPageNumbers,
    ro: romanianPageNumbers,
  });
  return `${title} · ${words.page.replace('{{number}}', String(part))}`;
}
