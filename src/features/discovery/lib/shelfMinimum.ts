/**
 * The smallest public shelf: no row of stories shows with fewer than five (S1-E5-24; the DESIGN
 * thread's rule, 23 Dec 2026).
 *
 * Why: a list follows the languages the reader reads (MARKETS-2c), and "Popular this week" holds
 * only stories people are reading, so in a language with few readers the row showed one story. A
 * public row under five now fills up from the same list in the other languages, the reader's own
 * languages first. A row that still has fewer than five doesn't show at all.
 * What stays as it is: a member's own rows (following, picked for them, the library), because one
 * story there is true and useful; the genre and mood pages; and a list whose language the reader picked.
 * Who calls it: useStoryShelf (fills up), DiscoverShelf (hides) and DiscoverPage (its second ad
 * waits for a row that shows). What it calls: oneOfAKind.
 */
import { followsReadingLanguages } from '@/lib/storyListQuestion';

import type { ListedStory, ListRequest } from '../api/storyLists';

import { oneOfAKind } from './oneOfAKind';

/** The fewest stories a public shelf shows. */
export const shelfMinimum = 5;

/**
 * Says whether a shelf is one of the public ones the rule is about.
 *
 * @param request - the shelf's list
 * @returns true for the lists on Home, Read and the landing pages that follow the reader's languages
 */
export function hasShelfMinimum(request: ListRequest): boolean {
  // Step 1: "Picked for you" is the member's own, and a language somebody picked is an answer.
  if (request.kind === 'picked' || request.languageCode !== null) return false;
  // Step 2: a genre or mood page's row belongs to that page.
  if ((request.genreSlug ?? request.moodSlug ?? null) !== null) return false;
  return followsReadingLanguages(request.kind);
}

/**
 * Says whether a shelf holds too few stories to show on its own. Several Bibles or anthems count
 * as one, because a varied row shows only one of each (S1-E11-85).
 *
 * @param stories - the shelf's first stories
 * @returns true under five
 */
export function isUnderShelfMinimum(stories: readonly ListedStory[]): boolean {
  return oneOfAKind(stories).length < shelfMinimum;
}

/**
 * Says whether a public shelf stays off the page because it holds too few stories in any language.
 *
 * @param request - the shelf's list
 * @param stories - the shelf's first stories, after it filled up
 * @returns true when the row is one the rule is about and has fewer than five
 */
export function isTooSmallToShow(request: ListRequest, stories: readonly ListedStory[]): boolean {
  return hasShelfMinimum(request) && isUnderShelfMinimum(stories);
}
