/**
 * Story lists: the shelves on Discover and the See all, category and tag pages (stories S1-E5-01,
 * S1-E5-09, S1-E5-02).
 *
 * Who calls it: hooks/useStoryShelf.ts and hooks/useStoryList.ts.
 * What it calls next: browse_stories() (…_s1_e5_01_browse_stories.sql), which applies every
 * reader rule in the database: ratings (CLAUDE.md rule 18), blocks, moderation and drafts. It
 * answers the writer's username and display name, never a user ID.
 * A story in several languages comes once, in the edition for this reader, with the languages it
 * exists in (`languages`) for the card's small tags; a story in one language has none
 * (TRANSLATE-1b; Robert, 16 Nov 2026).
 */
import type {
  CoverColourKey,
  CoverDesignKey,
  DrawnCoverChoice,
} from '@/components/covers/coverDesigns';
import { writerNameOnPage } from '@/lib/classicAuthorName';
import { storyListQuestion, type ReaderLanguages } from '@/lib/storyListQuestion';
import type { AppSupabaseClient } from '@/lib/supabase';
import { isForEveryone, type StoryRating, type StoryRatingReason } from '@/schemas/storyRatings';
import type { WriterRank } from '@/features/forums/lib/writerRanks';

import type { CookbookChip } from '../lib/cookbookChips';

/** The lists the database knows (browse_stories()'s list_kind). */
export type ListKind =
  | 'updated'
  | 'new'
  | 'completed'
  | 'category'
  | 'tag'
  | 'following'
  | 'writer'
  | 'popular'
  // AUDIT-2: the popular order, only stories people read (a score above 0); the home Trending shelf.
  | 'trending'
  | 'rising'
  | 'classics'
  | 'search'
  // S1-E4-03: one shelf of the reader's own library (the key is the shelf).
  | 'library'
  // S1-E2-06: stories that match what the reader said they like (signed in only).
  | 'picked'
  // S1-E13-01: someone's library, shown on their profile when they allow it (the key is the username).
  | 'reader_library'
  // IDEAS-1e: the stories shared most in the last 7 days.
  | 'shared'
  // GAPS-6: one reading list (the key is the list's ID); shown on its own page in the Library.
  | 'reading_list'
  // COOK-4e: books with a published recipe or how-to chapter (the key is the chips: recipes,
  // how_to, vegetarian, quick); the Cookbooks and guides shelf on Read and the cookery chips.
  | 'cookbooks'
  // S1-E5-17: the works of one classic writer (the key is the writer's ID, or "<ID>:<kind>").
  | 'classic_author';

/**
 * The reader's sort choices (S1-E5-02; popular from S1-E5-03; relevance, only for search, from
 * S1-E5-04; this week's shares, only for "Most shared this week", from IDEAS-1e); null keeps the
 * list's own order.
 */
export type SortOrder =
  | 'relevance'
  | 'popular'
  | 'updated'
  | 'newest'
  | 'oldest'
  | 'title_az'
  | 'title_za'
  | 'writer'
  // IDEAS-1e: this week's shares, only on the 'shared' list.
  | 'shared';

/** Ongoing or completed: the status filter. */
export type CompletionStatus = 'ongoing' | 'completed';

/**
 * The Length filter of the search results (user story 1.8, board A08): under 10 readable chapters
 * or 10 and more; the database counts them (browse_stories()).
 */
export const storyLengths = ['short', 'long'] as const;

/** One answer of the Length filter. */
export type StoryLength = (typeof storyLengths)[number];

/** Which list to read, with its filters. */
export interface ListRequest {
  kind: ListKind;
  /** The category slug, the tag, the username or the search term, for those kinds. */
  key: string | null;
  categorySlug: string | null;
  completion: CompletionStatus | null;
  /**
   * One language code; everyLanguage for no filter at all; or null, which means the languages the
   * reader reads on the lists that follow them (MARKETS-2c, readingLanguageKinds) and every
   * language on the others.
   */
  languageCode: string | null;
  sortOrder: SortOrder | null;
  /**
   * "Popular in" (MARKETS-2d), on the popular list only: a two-letter country code for that
   * country's ranking, everywhereRanking for the overall one, or null/absent when the page hasn't
   * picked yet (it then starts on the reader's own country, usePopularIn).
   */
  popularIn?: string | null;
  /** The Rating filter (user story 1.8): one rating, or null/absent for any. */
  storyRating?: StoryRating | null;
  /** The Length filter (user story 1.8): short, long, or null/absent for any. */
  storyLength?: StoryLength | null;
  /** The Genre filter (S1-E3-01): one genre slug, or null/absent for any. */
  genreSlug?: string | null;
  /**
   * The cookbook chips on a cookery genre page (COOK-4e, board K06b): with any on, the page reads
   * the cookbooks list with them as its key (cookbookListOf() in lib/cookbookChips.ts); empty or
   * absent for none.
   */
  cookbookChips?: readonly CookbookChip[];
  /** The Mood filter (MOODS-2): one mood slug, or null/absent for any. */
  moodSlug?: string | null;
  /**
   * "Ratings up to" (user story 1.5, board A05): the highest rating to show, or null/absent for
   * every rating the reader's age allows. It never lets in a rating above their age (rule 18).
   */
  highestRating?: StoryRating | null;
  /**
   * "Leave out" (user story 1.5, board A05): the reasons for a 16+ or 18+ rating whose stories
   * the reader doesn't want to see, or empty/absent for none.
   */
  leftOutLabels?: readonly StoryRatingReason[];
  /**
   * The meaning of a search's words as a bge-m3 vector, a JSON array as text (SEARCH-2d), or
   * null/absent to search by words alone. Only the search list with the Best match sort uses it,
   * and only while the semantic_search switch is on (the database checks the switch too).
   */
  queryMeaning?: string | null;
}

/** "Popular in › Everywhere": the overall ranking (MARKETS-2d). */
export const everywhereRanking = 'everywhere';

/**
 * The country a list asks the database to rank by.
 *
 * @param request - the list
 * @returns a two-letter country code, or null for the overall ranking
 */
export function popularInFor(request: ListRequest): string | null {
  if (request.kind !== 'popular') return null;
  const country = request.popularIn ?? null;
  if (country === null || !/^[A-Z]{2}$/.test(country)) return null;
  return country;
}

/** One story as a card. */
export interface ListedStory {
  /** The story's ID (never the writer's), used only to draw the automatic cover (S1-E3-13). */
  id: string;
  slug: string;
  title: string;
  blurb: string;
  /** rank: the writer's rank for the card's pill, or null (IDEAS-3a; story_card_writer_rank()). */
  writer: { handle: string; displayName: string; rank: WriterRank | null };
  categorySlug: string;
  languageCode: string;
  completionStatus: CompletionStatus;
  rating: StoryRating;
  coverKind: 'automatic' | 'drawn' | 'upload';
  drawnCover: DrawnCoverChoice | null;
  /** The cover's look and title font (cover.style, cover.title_font; bundle CALM-4). */
  coverStyle?: string | null;
  titleFont?: string | null;
  chapterCount: number;
  lastChapterPublishedAt: string | null;
  /**
   * The story's public reads total, on every list's rows (story_list_row_extras(); user story 1.8,
   * board A08; every list since NEWLOOK-4a, board A04); null on cards built elsewhere.
   */
  reads?: number | null;
  /** The writer chose "In the app only" and it applies now: the card's label (GAPS-15, Q4). */
  appOnly: boolean;
  /**
   * The languages the story can be read in, for the card's tags ("EN", "RO · original"); empty
   * for a story in one language, which shows no tag (TRANSLATE-1b; Robert, 16 Nov 2026).
   */
  languages: { code: string; isOriginal: boolean }[];
  /** A classic's translator, for "Translated by" under the author; null otherwise. */
  translatorName: string | null;
  /**
   * An official national anthem's country code, whose flag the cover draws (ANTHEM-FLAGS-1);
   * null or left out for every other story.
   */
  anthemFlag?: string | null;
  /** A classic's kind ("novel", "poem"), for the writer's page; null for a member's story (S1-E5-17). */
  workKind?: string | null;
  /** The address name of a classic writer's page, null when this reader finds none (S1-E5-17). */
  classicAuthorSlug?: string | null;
  /**
   * On the cookbooks list only: "recipes" when a published chapter is a recipe, "steps" when
   * the book holds only how-tos, for the card's "Cookbook" or "How-to" line (COOK-4e, board K06;
   * readCardLines reads the word, so this first-load file stays small).
   */
  cookbookKind?: string | null;
}

/** One page of a list. */
export interface StoryListPage {
  /** How many stories the whole list holds for this reader. */
  total: number;
  stories: ListedStory[];
  /**
   * The country whose ranking ordered the list, or null for the overall ranking: a country with
   * too few ranked stories falls back to it, and the page says so (MARKETS-2d).
   */
  popularIn: string | null;
  /**
   * True when the reader's languages held too few stories for a shelf, so this is the list in
   * every language with theirs first (S1-E5-24; lib/shelfMinimum.ts). Left out otherwise.
   */
  isFilledUp?: boolean;
}

/** One story as browse_stories() answers it. */
export interface ListedStoryRow {
  id: string;
  slug: string;
  title: string;
  blurb: string;
  writer: {
    handle: string;
    display_name: string;
    rank?: WriterRank | null;
    /**
     * A classic's record (story_classic_author()); a card uses the translator and, for an
     * official national anthem, its flag (ANTHEM-FLAGS-1). S1-E5-17: the kind of work and the
     * writer's page.
     */
    classic_author?: {
      translator_name?: string | null;
      anthem_flag?: string | null;
      work_kind?: string | null;
      slug?: string | null;
    } | null;
  };
  category_slug: string;
  language_code: string;
  completion_status: CompletionStatus;
  rating: StoryRating;
  cover: {
    kind: 'automatic' | 'drawn' | 'upload';
    design: string | null;
    background: string | null;
    accent: string | null;
    /** CALM-4 (story_card_json()); missing from functions that build their own cards. */
    style?: string | null;
    title_font?: string | null;
  };
  chapter_count: number;
  last_chapter_published_at: string | null;
  /** Every list's rows (NEWLOOK-4a): the story's public reads total (user story 1.8, board A08). */
  reads?: number;
  /** COOK-4e: the cookbooks list's rows only (story_cookbook_kind()). */
  cookbook_kind?: string | null;
  /** GAPS-15 (story_card_json()); missing from functions that build their own cards. */
  app_only?: boolean;
  /** TRANSLATE-1a (story_card_json()); missing from functions that build their own cards. */
  languages?: { language_code: string; is_original: boolean }[];
}

/**
 * The drawn cover's choice, when the writer drew one and every part is there.
 *
 * @param cover - the cover as stored
 * @returns the choice, or null for an automatic cover
 */
function drawnCoverOf(cover: ListedStoryRow['cover']): DrawnCoverChoice | null {
  if (cover.kind !== 'drawn') return null;
  if (cover.design === null || cover.background === null || cover.accent === null) return null;
  return {
    design: cover.design as CoverDesignKey,
    background: cover.background as CoverColourKey,
    accent: cover.accent as CoverColourKey,
  };
}

/**
 * What a card says about a classic: the translator, the anthem's flag, the kind of work and the
 * address name of the writer's page (S1-E5-17).
 *
 * @param classic - the classic's author as the database answered it; missing for a member's story
 * @returns the four facts, null where there is nothing to say
 */
function classicFactsOf(
  classic: ListedStoryRow['writer']['classic_author'],
): Pick<ListedStory, 'translatorName' | 'anthemFlag' | 'workKind' | 'classicAuthorSlug'> {
  return {
    translatorName: classic?.translator_name ?? null,
    anthemFlag: classic?.anthem_flag ?? null,
    workKind: classic?.work_kind ?? null,
    classicAuthorSlug: classic?.slug ?? null,
  };
}

/**
 * Turns one row into a ListedStory.
 *
 * @param row - the story as the database answered it
 * @returns the card's story
 */
export function toListedStory(row: ListedStoryRow): ListedStory {
  return {
    id: row.id,
    slug: row.slug,
    title: row.title,
    blurb: row.blurb,
    writer: {
      handle: row.writer.handle,
      displayName: writerNameOnPage(row.writer),
      rank: row.writer.rank ?? null,
    },
    categorySlug: row.category_slug,
    languageCode: row.language_code,
    completionStatus: row.completion_status,
    rating: row.rating,
    coverKind: row.cover.kind,
    drawnCover: drawnCoverOf(row.cover),
    coverStyle: row.cover.style ?? null,
    titleFont: row.cover.title_font ?? null,
    chapterCount: row.chapter_count,
    lastChapterPublishedAt: row.last_chapter_published_at,
    reads: row.reads ?? null,
    appOnly: row.app_only === true,
    languages: (row.languages ?? []).map((language) => ({
      code: language.language_code,
      isOriginal: language.is_original,
    })),
    ...classicFactsOf(row.writer.classic_author),
    cookbookKind: row.cookbook_kind,
  };
}

/** The optional filters browse_stories() takes by name. */
interface OptionalFilterArguments {
  story_rating?: StoryRating;
  story_length?: StoryLength;
  genre_slug?: string;
  mood_slug?: string;
  highest_rating?: StoryRating;
  left_out_labels?: StoryRatingReason[];
}

/**
 * The rating filters as the database's inputs (S1-E3-15). Everyone is two stored ratings, and
 * highest_rating 13_plus finds both; a list "up to" anything then adds nothing to it.
 *
 * @param request - the list and its filters
 * @returns story_rating or highest_rating, only what is set
 */
function ratingArguments(request: ListRequest): OptionalFilterArguments {
  const wanted = request.storyRating ?? null;
  const cap = request.highestRating ?? null;
  // Step 1: Everyone, picked as the rating or as the highest one.
  const isEveryone = [wanted, cap].some((rating) => rating !== null && isForEveryone(rating));
  const inputs: OptionalFilterArguments = {};
  if (isEveryone) inputs.highest_rating = '13_plus';
  else if (cap !== null) inputs.highest_rating = cap;
  // Step 2: Young Adult and Adult are one stored rating each.
  if (wanted !== null && !isForEveryone(wanted)) inputs.story_rating = wanted;
  return inputs;
}

/**
 * The Rating, Length, Genre and Mood filters as the database's inputs, only those that are set
 * (user story 1.8, board A08; the genre from S1-E3-01; the mood from MOODS-2; "Ratings up to"
 * and "Leave out" from user story 1.5, board A05).
 *
 * @param request - the list and its filters
 * @returns story_rating, story_length, genre_slug, mood_slug, highest_rating and left_out_labels
 *   when set
 */
function rangeFilterArguments(request: ListRequest): OptionalFilterArguments {
  const inputs: OptionalFilterArguments = {};
  if (request.storyLength != null) inputs.story_length = request.storyLength;
  if (request.genreSlug != null) inputs.genre_slug = request.genreSlug;
  if (request.moodSlug != null) inputs.mood_slug = request.moodSlug;
  Object.assign(inputs, ratingArguments(request));
  if (request.leftOutLabels !== undefined && request.leftOutLabels.length > 0) {
    inputs.left_out_labels = [...request.leftOutLabels];
  }
  return inputs;
}

/**
 * The meaning input browse_stories() gets: only on a search, only when known (SEARCH-2d).
 *
 * @param request - the list
 * @returns query_meaning, or nothing
 */
function meaningArgument(request: ListRequest): { query_meaning?: string } {
  if (request.kind !== 'search') return {};
  const queryMeaning = request.queryMeaning ?? null;
  return queryMeaning === null ? {} : { query_meaning: queryMeaning };
}

/**
 * Reads one page of a list.
 *
 * @param client - the shared Supabase client
 * @param request - the list and its filters
 * @param page - how many stories (pageSize) from where (offset), the reader's languages
 *   (MARKETS-2c, CLASSICS-ORDER) and, for a shelf that fills up with other languages (S1-E5-24),
 *   the languages that come first
 * @returns the page and the list's total
 * Errors: throws with Supabase's message when the database can't be reached or refuses the list.
 */
export async function fetchStoryList(
  client: AppSupabaseClient,
  request: ListRequest,
  page: {
    pageSize: number;
    offset: number;
    reader: ReaderLanguages;
    languagesFirst?: string;
  },
): Promise<StoryListPage> {
  // Step 1: the list, its languages, its order and its part are asked as the server's first HTML
  // asks them (S1-E5-39); of the other filters only those that are set are sent.
  const popularIn = popularInFor(request);
  const { data, error } = await client.rpc('browse_stories', {
    ...storyListQuestion(request, page.reader, page),
    ...(page.languagesFirst === undefined ? {} : { languages_first: page.languagesFirst }),
    ...(request.categorySlug === null ? {} : { category_slug: request.categorySlug }),
    ...(request.completion === null ? {} : { completion: request.completion }),
    ...(popularIn === null ? {} : { popular_in: popularIn }),
    ...rangeFilterArguments(request),
    ...meaningArgument(request),
  });
  if (error !== null) throw new Error(`Could not read the stories: ${error.message}`);
  // Step 2: the screen's shape.
  const answer = data as unknown as {
    total: number;
    stories: ListedStoryRow[];
    popular_in?: string | null;
  };
  return {
    total: answer.total,
    stories: answer.stories.map(toListedStory),
    popularIn: answer.popular_in ?? null,
  };
}
