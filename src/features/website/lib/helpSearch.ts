/**
 * helpSearch: the Help centre's search field, which narrows the help pages and questions already
 * on the page when the visitor presses Search (G5b, S1-E5-28; board Help, "How can we help?" with "Search help").
 *
 * Nothing is sent anywhere: the published pages and questions are already loaded, so the filter
 * runs in the browser. Accents and capitals are ignored, so "intrebari" finds "Întrebări".
 * A help page is found by its title, its section or any word of its text, title matches first: before
 * S1-E5-30 "password" found nothing, because the text was left out. A visitor reads the pages in
 * one language, so the search runs in that language.
 * Who calls it: HelpCentrePage. What it calls: withBrand, so "{{productName}}" matches the name, and
 * markdownAsPlainText, so the address inside a link never counts as a word.
 */
import type { HelpPageContent, QuestionContent } from '@/schemas/websiteContent';

import type { ParsedEntry } from '../hooks/useWebsiteContent';

import { withBrand } from './brandText';
import { markdownAsPlainText } from './cmsPlainText';

/**
 * Text folded for matching: lower case, accents removed, curly quotes made straight.
 *
 * @param text - any words
 * @returns the folded words
 */
export function foldForSearch(text: string): string {
  return text.normalize('NFD').replace(/\p{M}/gu, '').replace(/[‘’]/g, "'").toLowerCase();
}

/**
 * The words of the search, folded and split on spaces; every word must appear for a match.
 *
 * @param query - what the visitor typed
 * @returns the folded words, empty when the field is blank
 */
function searchWords(query: string): string[] {
  return foldForSearch(query)
    .split(/\s+/)
    .filter((word) => word !== '');
}

/**
 * Whether every search word appears somewhere in the given texts.
 *
 * @param texts - the fields to look in
 * @param words - the folded search words
 * @returns true when all the words are found (or there are no words)
 */
function matchesAll(texts: string[], words: string[]): boolean {
  const haystack = foldForSearch(texts.map((text) => withBrand(text)).join(' '));
  return words.every((word) => haystack.includes(word));
}

/**
 * How well a help page matches: in its title, with its section, or only with its text.
 *
 * @param content - the help page
 * @param words - the folded search words
 * @returns 0 for the best match, then 1 and 2; null when a word is nowhere on the page
 */
function helpPageRank(content: HelpPageContent, words: string[]): number | null {
  if (matchesAll([content.title], words)) return 0;
  if (matchesAll([content.title, content.section], words)) return 1;
  const text = markdownAsPlainText(content.body);
  return matchesAll([content.title, content.section, text], words) ? 2 : null;
}

/**
 * The help pages that match the search, by title, section or text (S1-E5-30).
 *
 * @param pages - the live help pages
 * @param query - what the visitor typed
 * @returns the matching pages, title matches first and otherwise in their order; all of them when
 * the field is blank
 */
export function matchingHelpPages(
  pages: ParsedEntry<HelpPageContent>[],
  query: string,
): ParsedEntry<HelpPageContent>[] {
  const words = searchWords(query);
  if (words.length === 0) return pages;
  // Step 1: keep the pages that hold every word, with how well each one matches.
  const matches = pages.flatMap((page) => {
    const rank = helpPageRank(page.content, words);
    return rank === null ? [] : [{ page, rank }];
  });
  // Step 2: the best matches first; the sort keeps the pages' own order inside each rank.
  matches.sort((first, second) => first.rank - second.rank);
  return matches.map((match) => match.page);
}

/**
 * The questions that match the search, by question or answer.
 *
 * @param questions - the live questions shown on Help
 * @param query - what the visitor typed
 * @returns the matching questions; all of them when the field is blank
 */
export function matchingQuestions(
  questions: ParsedEntry<QuestionContent>[],
  query: string,
): ParsedEntry<QuestionContent>[] {
  const words = searchWords(query);
  return questions.filter((entry) =>
    matchesAll([entry.content.question, markdownAsPlainText(entry.content.answer)], words),
  );
}
