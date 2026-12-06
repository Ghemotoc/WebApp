/**
 * otherLists: which lists the "Other lists" box offers beside a story list page (NEWLOOK-4b,
 * board A05 of the website new look, approved by Robert on 4 Dec 2026, 19:39 UTC).
 *
 * Who calls it: StoryListPage (whether to draw the side column) and OtherLists (its rows).
 * It lives apart from the component so the component file exports components only.
 */
import type { ListKind } from '../api/storyLists';

/** The lists the box can offer, in the order it offers them. */
export const offeredLists: readonly ListKind[] = [
  'popular',
  'updated',
  'completed',
  'rising',
  'new',
  'shared',
  'classics',
];

/**
 * True for a list the box can stand beside: one named by its kind alone.
 *
 * @param kind - the page's list
 * @returns whether the page shows the box
 */
export function hasOtherLists(kind: ListKind): boolean {
  return offeredLists.includes(kind);
}
