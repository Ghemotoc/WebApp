/**
 * The series side of a book's Atlas (PREMIUM-2b, board E42): which series a book is in, putting
 * one of its characters, Story world entries or ideas into the series, and "Add from the series".
 *
 * Who calls it: hooks/useSeriesItems.ts, and api/characters.ts, api/bible.ts and api/ideas.ts for
 * the series summary each read carries.
 * What it calls next: Supabase (supabase/migrations/…_premium2b_series_items.sql):
 * - move_plan_item_to_series(): an item of this book joins the series;
 * - use_series_item(): this book starts using a series item made in another book;
 * - series_items_to_add(): the series items this book doesn't use yet.
 * Only the writer reads or changes any of it. Premium: the database refuses new series items with
 * the hint "premium" once premium closes (PREMIUM-1); the screen shows the premium note then.
 */
import type { AppSupabaseClient } from '@/lib/supabase';

import { checkedAnswer } from './checkedAnswer';

/** The series a book is in, as the Atlas pages show it. */
export interface BookSeries {
  slug: string;
  name: string;
  /** How many live books the series has. */
  bookCount: number;
}

/** The series as story_cast(), story_bible() and story_ideas() answer it. */
export interface BookSeriesRow {
  slug: string;
  name: string;
  book_count: number;
}

/**
 * Turns the database's series summary into the page's.
 *
 * @param row - the summary, or null for a book in no series
 * @returns the series, or null
 */
export function toBookSeries(row: BookSeriesRow | null | undefined): BookSeries | null {
  if (row === null || row === undefined) return null;
  return { slug: row.slug, name: row.name, bookCount: row.book_count };
}

/** The kinds of item a series can share; relationships follow their characters. */
export type SeriesItemKind = 'character' | 'entry' | 'idea';

/** One series item this book doesn't use yet, for "Add from the series". */
export interface SeriesItemToAdd {
  kind: 'character' | 'entry';
  id: string;
  /** A character's name or an entry's title. */
  name: string;
  /** A character's role key (protagonist, supporting), or null for an entry. */
  role: string | null;
  /** The character in a line, or the start of an entry's text. */
  summary: string;
  /** The book it was made in. */
  bookTitle: string;
}

/** One item as series_items_to_add() answers it. */
interface SeriesItemToAddRow {
  kind: 'character' | 'entry';
  id: string;
  name: string;
  role: string | null;
  summary: string;
  book_title: string;
}

/** The cache key of one book's "Add from the series" list. */
export const seriesItemsToAddQueryKey = (userId: string | null, slug: string) => [
  'series-items-to-add',
  userId,
  slug,
];

/**
 * Reads the series items one book doesn't use yet.
 *
 * @param client - the shared Supabase client
 * @param slug - the book's address
 * @returns the items, characters first, or an empty list for a book in no series
 * Errors: throws when the database can't be reached or the book isn't the writer's.
 */
export async function fetchSeriesItemsToAdd(
  client: AppSupabaseClient,
  slug: string,
): Promise<SeriesItemToAdd[]> {
  const answer = await client.rpc('series_items_to_add', { story_slug: slug });
  const data = checkedAnswer(answer, 'read the series items');
  // Step 1: the database's rows, turned into the page's names.
  const rows = (data.items ?? []) as unknown as SeriesItemToAddRow[];
  return rows.map((row) => ({
    kind: row.kind,
    id: row.id,
    name: row.name,
    role: row.role,
    summary: row.summary,
    bookTitle: row.book_title,
  }));
}

/**
 * Puts one of this book's characters, Story world entries or ideas into its series, so every book
 * of the series can use it.
 *
 * @param client - the shared Supabase client
 * @param kind - what the item is
 * @param itemId - the item
 * Errors: throws when the database refuses it (the book is in no series, or premium has closed:
 *   hint premium) or can't be reached.
 */
export async function moveItemToSeries(
  client: AppSupabaseClient,
  kind: SeriesItemKind,
  itemId: string,
): Promise<void> {
  const answer = await client.rpc('move_plan_item_to_series', {
    item_kind: kind,
    item_id: itemId,
  });
  checkedAnswer(answer, 'move the item into the series');
}

/**
 * "Add from the series": this book starts using a series character or entry.
 *
 * @param client - the shared Supabase client
 * @param slug - the book's address
 * @param kind - 'character' or 'entry'
 * @param itemId - the series item
 * Errors: throws when the database refuses it (another series, or premium has closed: hint
 *   premium) or can't be reached.
 */
export async function addSeriesItemToBook(
  client: AppSupabaseClient,
  slug: string,
  kind: 'character' | 'entry',
  itemId: string,
): Promise<void> {
  const answer = await client.rpc('use_series_item', {
    story_slug: slug,
    item_kind: kind,
    item_id: itemId,
  });
  checkedAnswer(answer, 'add the series item');
}
