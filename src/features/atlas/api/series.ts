/**
 * A writer's series of books and the reader's series page (story PREMIUM-2a; Robert, 30 Nov 2026;
 * boards E39 Make a series, E40 Series Atlas and B20 the reader's series page).
 *
 * Who calls it: ../hooks/useMySeries.ts, ../hooks/useSeriesAtlas.ts, ../hooks/usePublicSeries.ts.
 * What it calls next: the series functions in supabase/migrations/…_premium2a_02_series.sql. The
 * database checks every rule (only the writer's own stories, one series per story, premium
 * atlas_series to make one or add a book); a refusal comes back as an AtlasChangeError with the
 * database's hint (premium, in_another_series, name_required, name_too_long, no_books, not_found).
 */
import type { CoverColourKey, CoverDesignKey } from '@/components/covers/coverDesigns';
import type { AppSupabaseClient } from '@/lib/supabase';

import { checkedAnswer } from './checkedAnswer';

/** One book of the writer's series, as my_series() lists it. */
export interface SeriesBookLink {
  storyId: string;
  slug: string;
  title: string;
  position: number;
}

/** One of the writer's series with its books in order. */
export interface MySeries {
  id: string;
  slug: string;
  name: string;
  showsOnReaderPage: boolean;
  books: SeriesBookLink[];
}

/** Old plans that share a series name, suggested on Make a series (board E39). */
export interface SeriesSuggestion {
  name: string;
  storyIds: string[];
}

/** One book on the series Atlas home (board E40). */
export interface SeriesAtlasBook extends SeriesBookLink {
  completionStatus: string;
  rating: string;
  chapterCount: number;
  /**
   * "8 series characters, 2 only in this book" (board E40): how many series characters the book
   * uses and how many characters are its own. Counted by series_atlas() since the 8b database
   * part (migration 20270205101019); a book without them shows no line.
   */
  seriesCharacterCount?: number;
  ownCharacterCount?: number;
}

/** One shared area of a series: how many items, and the first few names (board E40). */
export interface SeriesSharedArea {
  count: number;
  /** Up to three names to show after the count; empty for areas listed by count only. */
  names: string[];
}

/** What a series shares across its books, for "Shared by the series" (board E40). */
export interface SeriesShared {
  characters: SeriesSharedArea;
  relationships: SeriesSharedArea;
  world: SeriesSharedArea;
  ideas: SeriesSharedArea;
}

/** The series Atlas home, for its writer. */
export interface SeriesAtlas {
  series: { id: string; slug: string; name: string; showsOnReaderPage: boolean };
  books: SeriesAtlasBook[];
  /** What the series shares, from series_shared_json() (the 8b database part); none shows no card. */
  shared?: SeriesShared;
}

/** One book on the reader's series page (board B20). */
export interface PublicSeriesBook {
  storyId: string;
  slug: string;
  title: string;
  bookNumber: number;
  blurb: string;
  completionStatus: string;
  rating: string;
  genreSlugs: string[];
  languageCode: string;
  chapterCount: number;
  /** The first chapter readers can open, for Start reading; null when there is none (PREMIUM-2d). */
  firstChapterCode: string | null;
  /** The cover, as the drawn cover and StoryCoverArt read it. */
  coverKind: 'automatic' | 'drawn' | 'upload';
  coverStyle: string | null;
  titleFont: string | null;
  drawnCover: { design: CoverDesignKey; background: CoverColourKey; accent: CoverColourKey } | null;
}

/** The reader's series page. */
export interface PublicSeries {
  series: { id: string; slug: string; name: string };
  writer: { handle: string; penName: string | null };
  books: PublicSeriesBook[];
  isMine: boolean;
  /**
   * "In every book" (PREMIUM-2d): the series characters every listed book uses, and the book
   * whose Atlas "See the cast and places" opens; null when no book shares its characters.
   */
  inEveryBook: { characters: { id: string; name: string }[]; atlasStorySlug: string } | null;
}

/** "Book 2 of The Salt Mine books" on a story page. */
export interface StorySeriesLine {
  seriesSlug: string;
  seriesName: string;
  bookNumber: number;
}

/** Which way Earlier and Later move a book. */
export type SeriesMoveDirection = 'earlier' | 'later';

/**
 * Lists the signed-in writer's series with their books.
 *
 * @param client - the signed-in Supabase client
 * @returns the series, by name
 * @throws Error when the database refuses (signed out) or can't be reached
 */
export async function fetchMySeries(client: AppSupabaseClient): Promise<MySeries[]> {
  const { data, error } = await client.rpc('my_series');
  if (error !== null) throw new Error(`Could not read your series: ${error.message}`);
  return data as unknown as MySeries[];
}

/**
 * Reads the series old plans suggest (story_plans.series_name shared by two or more stories).
 *
 * @param client - the signed-in Supabase client
 * @returns the suggestions; nothing is made
 * @throws Error when the database refuses or can't be reached
 */
export async function fetchSeriesSuggestions(
  client: AppSupabaseClient,
): Promise<SeriesSuggestion[]> {
  const { data, error } = await client.rpc('series_suggestions');
  if (error !== null) throw new Error(`Could not read the suggestions: ${error.message}`);
  return data as unknown as SeriesSuggestion[];
}

/**
 * Makes a series of the writer's stories, in the order given.
 *
 * @param client - the signed-in Supabase client
 * @param name - the series' name, up to 120 characters
 * @param storyIds - the books, in order
 * @returns the new series' address
 * @throws AtlasChangeError with the database's hint when it refuses
 */
export async function createSeries(
  client: AppSupabaseClient,
  name: string,
  storyIds: string[],
): Promise<string> {
  const answer = await client.rpc('create_series', { series_name: name, story_ids: storyIds });
  checkedAnswer({ data: { outcome: 'ok' }, error: answer.error }, 'make the series');
  return answer.data as string;
}

/**
 * Reads the series Atlas home for its writer.
 *
 * @param client - the signed-in Supabase client
 * @param seriesSlug - the series' address
 * @returns the series and its books, or null when the writer has no series there
 * @throws Error when the database refuses or can't be reached
 */
export async function fetchSeriesAtlas(
  client: AppSupabaseClient,
  seriesSlug: string,
): Promise<SeriesAtlas | null> {
  const answer = await client.rpc('series_atlas', { series_slug: seriesSlug });
  const data = checkedAnswer(answer, 'read the series', ['ok', 'not_found']);
  if (data.outcome === 'not_found') return null;
  return data as unknown as SeriesAtlas;
}

/**
 * Runs one of the series changes that answer nothing (rename, move, add, remove, show, delete).
 *
 * @param answer - what the database function answered
 * @param action - the words for the error message
 * @throws AtlasChangeError with the database's hint when it refused
 */
function checkedChange(
  answer: { error: { message: string; hint?: string | null } | null },
  action: string,
) {
  checkedAnswer({ data: { outcome: 'ok' }, error: answer.error }, action);
}

/**
 * The writer's changes to one series (Series settings and the book rows on board E40).
 *
 * @param client - the signed-in Supabase client
 * @param seriesSlug - the series' address
 * @returns one function per change; each throws AtlasChangeError when the database refuses
 */
export function seriesChangers(client: AppSupabaseClient, seriesSlug: string) {
  return {
    rename: async (name: string) =>
      checkedChange(
        await client.rpc('rename_series', { series_slug: seriesSlug, new_name: name }),
        'rename the series',
      ),
    move: async (storyId: string, direction: SeriesMoveDirection) =>
      checkedChange(
        await client.rpc('move_series_book', {
          series_slug: seriesSlug,
          target_story_id: storyId,
          direction,
        }),
        'move the book',
      ),
    addStory: async (storyId: string) =>
      checkedChange(
        await client.rpc('add_series_story', { series_slug: seriesSlug, target_story_id: storyId }),
        'add the story',
      ),
    removeStory: async (storyId: string) =>
      checkedChange(
        await client.rpc('remove_series_story', {
          series_slug: seriesSlug,
          target_story_id: storyId,
        }),
        'take the story out',
      ),
    setShownToReaders: async (isShown: boolean) =>
      checkedChange(
        await client.rpc('set_series_on_reader_page', {
          series_slug: seriesSlug,
          is_shown: isShown,
        }),
        'change who sees the series page',
      ),
    remove: async () =>
      checkedChange(
        await client.rpc('delete_series', { series_slug: seriesSlug }),
        'delete the series',
      ),
  };
}

/**
 * Reads the reader's series page.
 *
 * @param client - the Supabase client (signed in or not)
 * @param seriesSlug - the series' address
 * @returns the page, or null when this reader may not see the series
 * @throws Error when the database can't be reached
 */
export async function fetchPublicSeries(
  client: AppSupabaseClient,
  seriesSlug: string,
): Promise<PublicSeries | null> {
  const answer = await client.rpc('public_series', { series_slug: seriesSlug });
  const data = checkedAnswer(answer, 'read the series', ['ok', 'not_found']);
  if (data.outcome === 'not_found') return null;
  return data as unknown as PublicSeries;
}

/**
 * Reads "Book 2 of …" for a story page.
 *
 * @param client - the Supabase client (signed in or not)
 * @param storySlug - the story's address
 * @returns the line, or null when the story is in no series this reader may see
 * @throws Error when the database can't be reached
 */
export async function fetchStorySeriesLine(
  client: AppSupabaseClient,
  storySlug: string,
): Promise<StorySeriesLine | null> {
  const { data, error } = await client.rpc('story_series_line', { story_slug: storySlug });
  if (error !== null) throw new Error(`Could not read the series: ${error.message}`);
  return (data as unknown as StorySeriesLine | null) ?? null;
}
