/**
 * helpOrder: the order of the help pages and the three pages of the yellow note (S1-E20-04). Both
 * come with each page from the database, where they are kept once for every language.
 * Who calls it: HelpCentrePage. What it calls: nothing.
 */
import type { HelpPageContent } from '@/schemas/websiteContent';

import type { ParsedEntry } from '../hooks/useWebsiteContent';

/**
 * A page's place in the six groups. A page in no group yet comes after the others.
 *
 * @param page - the help page
 * @returns the number to sort by
 */
function placeOf(page: ParsedEntry<HelpPageContent>): number {
  return page.content.order ?? Number.MAX_SAFE_INTEGER;
}

/**
 * Puts the help pages in the order of the six groups.
 *
 * @param pages - the live help pages
 * @returns a new list; pages without a place keep their own order at the end
 */
export function inHelpOrder(pages: ParsedEntry<HelpPageContent>[]): ParsedEntry<HelpPageContent>[] {
  return [...pages].sort((first, second) => placeOf(first) - placeOf(second));
}

/** How many pages the note holds. */
const notePageCount = 3;

/**
 * The pages of the note, in the order that staff chose.
 *
 * @param pages - the live help pages
 * @returns three pages, or none when one of the three is missing
 */
export function pagesInNote(pages: ParsedEntry<HelpPageContent>[]): ParsedEntry<HelpPageContent>[] {
  const picked = pages
    .filter((page) => page.content.notePlace !== undefined)
    .sort((first, second) => (first.content.notePlace ?? 0) - (second.content.notePlace ?? 0));
  return picked.length === notePageCount ? picked : [];
}
