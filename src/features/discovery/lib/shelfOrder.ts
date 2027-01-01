/**
 * The order of the Read page's rows, and how many books each row asks for (S1-E5-03, S1-E20-05).
 *
 * A lower row leaves out the books that the rows above it show, so it asks for more than it shows:
 * 50 instead of 21. Only the first public row keeps 21, and so do a member's own rows, which lose
 * no book to the others.
 * Who calls it: DiscoverPage and hooks/useRowSizeOnRead.ts. What it calls: nothing.
 */
import { longShelfRows, shelfRows } from '@/lib/storyListQuestion';

import type { ListKind } from '../api/storyLists';

/**
 * The decided shelf order, used until the setting arrives or if it can't be read (S1-E5-03;
 * board A04's order since NEWLOOK-4). "categories" stands for one shelf per category.
 */
export const defaultShelfOrder = [
  'following',
  'popular',
  'classics',
  'writers',
  'categories',
] as const;

/** The rows that belong to the member: they lose no book to another row and take none from it. */
const membersOwnRows: ReadonlySet<string> = new Set<ListKind>(['following', 'picked']);

/**
 * Says whether a row is the member's own.
 *
 * @param word - one word of the discover_shelves setting
 * @returns true for the writers they follow and "Picked for you"
 */
export function isMembersOwnRow(word: string): boolean {
  return membersOwnRows.has(word);
}

/**
 * How many books a row of Read asks for.
 *
 * @param word - the row's word in the setting
 * @param words - the setting's words, in order
 * @returns 21 or 50
 */
export function rowSizeInOrder(word: string, words: readonly string[]): number {
  if (isMembersOwnRow(word)) return shelfRows;
  // "writers" shows people, not books, so a row after it may still be the first with books.
  const firstWord = words.find((other) => !isMembersOwnRow(other) && other !== 'writers');
  return word === firstWord ? shelfRows : longShelfRows;
}
