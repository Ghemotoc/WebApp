/**
 * What a joining book brings to its series (PREMIUM-2c, board E41 "A book joins the series"):
 * reading the same-name pairs and the book's other items, and applying the writer's choices.
 *
 * Who calls it: hooks/useSeriesJoin.ts. What it calls next: Supabase
 * (supabase/migrations/…_premium2c_book_joins.sql):
 * - series_join_choices(): the same-name pairs, then the book's other items;
 * - apply_series_join(): every choice at once, so a refusal changes nothing.
 * Only the writer reads or changes any of it. Premium: once premium closes, the database refuses a
 * move or a merge with the hint "premium" (PREMIUM-1); Keep both and Keep in the book stay free.
 */
import type { Json } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';

import { checkedAnswer } from './checkedAnswer';

/** One side of a same-name pair: a character (role and sheet) or a Story world entry (body, tags). */
export interface JoinPairSide {
  id: string;
  /** A character's name or an entry's title. */
  name: string;
  /** A character's role key, or undefined for an entry. */
  role?: string;
  /** A character's sheet lines by key, or undefined for an entry. */
  sheet?: Record<string, string>;
  /** An entry's text, or undefined for a character. */
  body?: string;
  /** An entry's tags, or undefined for a character. */
  tags?: string[];
  /** The series side only: the number of the book it was made in. */
  bookNumber?: number;
}

/** A book's item with the same name as a series item made in another book. */
export interface JoinPair {
  kind: 'character' | 'entry';
  bookItem: JoinPairSide;
  seriesItem: JoinPairSide;
}

/** One of the book's other items, which the writer moves into the series or keeps. */
export interface JoinOtherItem {
  kind: 'character' | 'entry' | 'idea';
  id: string;
  /** A character's name, an entry's title or an idea's text. */
  name: string;
}

/** Everything "What <book> brings" shows. */
export interface SeriesJoinChoices {
  series: { slug: string; name: string };
  book: { slug: string; title: string; number: number };
  sameName: JoinPair[];
  others: JoinOtherItem[];
}

/** One side of a pair as series_join_choices() answers it. */
interface JoinPairSideRow {
  id: string;
  name: string;
  role?: string;
  sheet?: Record<string, string> | null;
  body?: string;
  tags?: string[] | null;
  book_number?: number;
}

/** One pair as series_join_choices() answers it. */
interface JoinPairRow {
  kind: 'character' | 'entry';
  book_item: JoinPairSideRow;
  series_item: JoinPairSideRow;
}

/** What the writer chose for one same-name pair. */
export type SameNameChoice =
  | {
      kind: JoinPair['kind'];
      bookId: string;
      seriesId: string;
      choice: 'merge';
      picks: Record<string, 'book'>;
    }
  | {
      kind: JoinPair['kind'];
      bookId: string;
      seriesId: string;
      choice: 'keep_both';
      newName: string;
    }
  | {
      kind: JoinPair['kind'];
      bookId: string;
      seriesId: string;
      choice: 'use_series';
      ideaBody: string;
    };

/** What the writer chose for one of the other items. */
export interface OtherItemChoice {
  kind: JoinOtherItem['kind'];
  id: string;
  choice: 'move' | 'keep';
}

/** The cache key of one book's "What it brings". */
export const seriesJoinQueryKey = (
  userId: string | null,
  seriesSlug: string,
  storySlug: string,
) => ['series-join', userId, seriesSlug, storySlug];

/**
 * Turns one side of a pair into the page's names.
 *
 * @param row - the side as the database answers it
 * @returns the side, with only the fields its kind has
 */
function toPairSide(row: JoinPairSideRow): JoinPairSide {
  return {
    id: row.id,
    name: row.name,
    role: row.role,
    sheet: row.sheet ?? undefined,
    body: row.body,
    tags: row.tags ?? undefined,
    bookNumber: row.book_number,
  };
}

/**
 * Reads what a book brings to its series.
 *
 * @param client - the shared Supabase client
 * @param seriesSlug - the series' address
 * @param storySlug - the book's address
 * @returns the choices, or null when the book isn't the writer's or isn't in that series
 * Errors: throws when the database can't be reached.
 */
export async function fetchSeriesJoinChoices(
  client: AppSupabaseClient,
  seriesSlug: string,
  storySlug: string,
): Promise<SeriesJoinChoices | null> {
  const answer = await client.rpc('series_join_choices', {
    series_slug: seriesSlug,
    story_slug: storySlug,
  });
  const data = checkedAnswer(answer, 'read what the book brings', ['ok', 'not_found']);
  // Step 1: a book that isn't this writer's, or isn't in this series, has nothing to show.
  if (data.outcome === 'not_found') return null;
  // Step 2: the database's rows, turned into the page's names.
  const pairs = (data.same_name ?? []) as JoinPairRow[];
  return {
    series: data.series as SeriesJoinChoices['series'],
    book: data.book as SeriesJoinChoices['book'],
    sameName: pairs.map((pair) => ({
      kind: pair.kind,
      bookItem: toPairSide(pair.book_item),
      seriesItem: toPairSide(pair.series_item),
    })),
    others: (data.others ?? []) as JoinOtherItem[],
  };
}

/**
 * Turns one same-name choice into the database's shape.
 *
 * @param choice - the writer's choice for one pair
 * @returns the choice as apply_series_join() reads it
 */
function toSameNameRow(choice: SameNameChoice): Record<string, Json> {
  const both = { kind: choice.kind, book_id: choice.bookId, series_id: choice.seriesId };
  if (choice.choice === 'merge') return { ...both, choice: 'merge', picks: choice.picks };
  if (choice.choice === 'keep_both')
    return { ...both, choice: 'keep_both', new_name: choice.newName };
  return { ...both, choice: 'use_series', idea_body: choice.ideaBody };
}

/**
 * "Add to the series": applies every choice at once.
 *
 * @param client - the shared Supabase client
 * @param seriesSlug - the series' address
 * @param storySlug - the book's address
 * @param choices - the pairs' choices and the other items' choices
 * Errors: throws AtlasChangeError when the database refuses (hint premium, not_a_pair,
 *   not_this_book) and Error when the book isn't found or the database can't be reached.
 */
export async function applySeriesJoin(
  client: AppSupabaseClient,
  seriesSlug: string,
  storySlug: string,
  choices: { sameName: SameNameChoice[]; items: OtherItemChoice[] },
): Promise<void> {
  const answer = await client.rpc('apply_series_join', {
    series_slug: seriesSlug,
    story_slug: storySlug,
    choices: {
      same_name: choices.sameName.map(toSameNameRow),
      items: choices.items.map((item) => ({ kind: item.kind, id: item.id, choice: item.choice })),
    },
  });
  checkedAnswer(answer, 'add the book to the series');
}
