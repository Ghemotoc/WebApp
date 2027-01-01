/**
 * The database calls of the writer's First readers page (story S1-E3-24): who reads a draft
 * chapter before it is published, the three questions, sharing and stopping.
 *
 * Who may be added, how many and for how long is decided in the database
 * (supabase/migrations/…_s1_e3_24_first_readers.sql); this file only asks and reads the answers.
 * Who calls it: hooks/useFirstReaders.ts.
 */
import { kindPlaceFromRow, type ChapterKindPlace } from '@/lib/chapter-kinds';
import type { Enums } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';

/** Someone the writer may add, or has picked but not shared with yet. */
export interface FirstReaderPerson {
  handle: string;
  displayName: string;
  /** True when this person follows the writer: they get the chapter without a request. */
  follows: boolean;
}

/** Someone the chapter is shared with. */
export interface FirstReader extends FirstReaderPerson {
  id: string;
  /**
   * False once the reader stopped or may no longer be shared with; never which one. After "No
   * thanks" it stays true, so the writer learns nothing (Vera, PRIVACY, 28 Dec 2026).
   */
  isReading: boolean;
  sharedAt: string;
  answeredAt: string | null;
  /** The answers to open, or null while there are none. */
  answersId: string | null;
}

/** Why a chapter can't be shared, or shared again. */
export type SharingProblem =
  'not_active' | 'published' | 'layout' | 'hidden' | 'rating' | 'empty' | 'too_long' | 'html';

/** Everything the page shows. */
export interface FirstReadersPageData {
  problem: SharingProblem | null;
  /** The most people who may read one chapter. */
  limit: number;
  /** The rating readers would get now: the higher of the story's and the chapter's own. */
  rating: Enums<'story_rating'>;
  chapter: { code: string; place: ChapterKindPlace };
  story: { slug: string; title: string };
  /** When the copy that readers see was made; null while the chapter isn't shared. */
  sharedAt: string | null;
  /** True when the draft is no longer what readers see. */
  hasChanged: boolean;
  /** The three questions readers get; null while the chapter isn't shared. */
  questions: string[] | null;
  people: FirstReader[];
  suggestions: FirstReaderPerson[];
}

/** A person as the database's JSON has them. */
interface PersonRow {
  handle: string;
  display_name: string;
  follows: boolean;
}

/** The JSON first_readers_page() answers. */
interface PageRow {
  problem: string | null;
  limit: number;
  rating: Enums<'story_rating'>;
  chapter: {
    code: string;
    position: number;
    kind?: string | null;
    kind_number?: number | null;
  };
  story: { slug: string; title: string };
  shared_at: string | null;
  has_changed: boolean;
  questions: string[] | null;
  people: (PersonRow & {
    id: string;
    is_reading: boolean;
    shared_at: string;
    answered_at: string | null;
    answers_id: string | null;
  })[];
  suggestions: PersonRow[];
}

/** What a refusal means for the page; anything unknown is 'failed'. */
export type FirstReadersFailure =
  SharingProblem | 'cannot_add' | 'full' | 'daily' | 'nobody' | 'question' | 'failed';

const knownFailures: ReadonlySet<string> = new Set<FirstReadersFailure>([
  'not_active',
  'published',
  'layout',
  'hidden',
  'rating',
  'empty',
  'too_long',
  'html',
  'cannot_add',
  'full',
  'daily',
  'nobody',
  'question',
]);

/** A refusal in words the page can show. */
export class FirstReadersError extends Error {
  /** Why, as a key under "problems" in the firstReaders texts. */
  readonly failure: FirstReadersFailure;
  /** The username that can't be added, for 'cannot_add'. */
  readonly handle: string | null;

  constructor(failure: FirstReadersFailure, handle: string | null = null) {
    super(`First readers: ${failure}`);
    this.failure = failure;
    this.handle = handle;
  }
}

/**
 * Turns the database's refusal into one the page can show.
 *
 * @param error - Supabase's error; its hint reads "first_readers:<reason>" or
 *   "first_readers:cannot_add:<username>"
 * @returns the error to throw
 */
export function firstReadersErrorFrom(error: { hint?: string | null }): FirstReadersError {
  const [area, reason = '', handle] = (error.hint ?? '').split(':');
  if (area !== 'first_readers' || !knownFailures.has(reason))
    return new FirstReadersError('failed');
  return new FirstReadersError(reason as FirstReadersFailure, handle ?? null);
}

/** One person from their JSON row. */
function personFrom(row: PersonRow): FirstReaderPerson {
  return { handle: row.handle, displayName: row.display_name, follows: row.follows };
}

/**
 * Reads the page's JSON.
 *
 * @param data - what first_readers_page() answered
 * @returns the page, or null when the chapter isn't the writer's or the switch is off
 */
export function firstReadersPageFrom(data: unknown): FirstReadersPageData | null {
  if (data === null || data === undefined) return null;
  const row = data as PageRow;
  const place = kindPlaceFromRow(row.chapter, {
    number: row.chapter.position,
    lastChapterNumber: null,
  });
  return {
    problem: row.problem as SharingProblem | null,
    limit: row.limit,
    rating: row.rating,
    chapter: { code: row.chapter.code, place },
    story: row.story,
    sharedAt: row.shared_at,
    hasChanged: row.has_changed,
    questions: row.questions,
    people: row.people.map((person) => ({
      ...personFrom(person),
      id: person.id,
      isReading: person.is_reading,
      sharedAt: person.shared_at,
      answeredAt: person.answered_at,
      answersId: person.answers_id,
    })),
    suggestions: row.suggestions.map(personFrom),
  };
}

/**
 * Reads the page of one of the writer's own chapters.
 *
 * @returns the page, or null when there is no such chapter
 * Errors: throws when the database can't be reached.
 */
export async function fetchFirstReadersPage(
  client: AppSupabaseClient,
  chapterCode: string,
): Promise<FirstReadersPageData | null> {
  const { data, error } = await client.rpc('first_readers_page', { chapter_code: chapterCode });
  if (error !== null) throw firstReadersErrorFrom(error);
  return firstReadersPageFrom(data);
}

/**
 * Looks up a typed username before the chapter is shared.
 *
 * @returns the person, or null when they can't be added (the database never says why)
 */
export async function findFirstReader(
  client: AppSupabaseClient,
  chapterCode: string,
  handle: string,
): Promise<FirstReaderPerson | null> {
  const { data, error } = await client.rpc('first_reader_person', {
    chapter_code: chapterCode,
    wanted_handle: handle,
  });
  if (error !== null) throw firstReadersErrorFrom(error);
  return data === null ? null : personFrom(data as unknown as PersonRow);
}

/** Shares the chapter as it is now; an empty list of people shares a new version with the readers there are. */
export async function shareWithFirstReaders(
  client: AppSupabaseClient,
  chapterCode: string,
  handles: string[],
  questions: string[],
): Promise<void> {
  const { error } = await client.rpc('share_with_first_readers', {
    chapter_code: chapterCode,
    people: handles,
    questions,
  });
  if (error !== null) throw firstReadersErrorFrom(error);
}

/** Adds one person to a chapter that is shared already. */
export async function addFirstReader(
  client: AppSupabaseClient,
  chapterCode: string,
  handle: string,
): Promise<void> {
  const { error } = await client.rpc('add_first_reader', {
    chapter_code: chapterCode,
    wanted_handle: handle,
  });
  if (error !== null) throw firstReadersErrorFrom(error);
}

/** Takes one reader off the chapter; they can't open it any more. */
export async function removeFirstReader(
  client: AppSupabaseClient,
  readerRowId: string,
): Promise<void> {
  const { error } = await client.rpc('remove_first_reader', { reader_row_id: readerRowId });
  if (error !== null) throw firstReadersErrorFrom(error);
}

/** Ends the sharing; the chapter stays a draft. */
export async function stopFirstReaders(
  client: AppSupabaseClient,
  chapterCode: string,
): Promise<void> {
  const { error } = await client.rpc('stop_first_readers', { chapter_code: chapterCode });
  if (error !== null) throw firstReadersErrorFrom(error);
}
