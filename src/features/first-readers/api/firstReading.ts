/**
 * The database calls of the reader's side of first readers (story S1-E3-24): the request, the
 * chapter as it was shared, the answers, and the same answers in the writer's Inbox.
 *
 * Whether the chapter may be opened is decided in the database each time it is asked for
 * (supabase/migrations/…_s1_e3_24_first_readers.sql); a closed chapter comes back without its text.
 * Who calls it: hooks/useFirstReading.ts and hooks/useAnswersReceived.ts.
 */
import { kindPlaceFromRow, type ChapterKindPlace } from '@/lib/chapter-kinds';
import type { Enums } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';

/** The writer or the reader, as the other one sees them. */
export interface FirstReadingPerson {
  handle: string;
  displayName: string;
}

/** The chapter as it was when the writer shared it. */
export interface SharedCopy {
  id: string;
  title: string;
  place: ChapterKindPlace;
  languageCode: string;
  body: string;
  wordCount: number;
  /** True when the draft had pictures or videos, which readers don't get. */
  hasPicturesLeftOut: boolean;
  layout: string;
  isCentredPoem: boolean;
  hasLineNumbers: boolean;
  questions: string[];
}

/** One of the reader's own answers. */
export interface OwnAnswer {
  id: string;
  number: number;
  question: string;
  body: string;
}

/** What the reader sees of one shared chapter. */
export interface FirstReading {
  id: string;
  /** asked: waiting for Read or No thanks; open: may be read; closed: no longer, never why. */
  state: 'asked' | 'open' | 'closed';
  writer: FirstReadingPerson;
  storyTitle: string | null;
  rating: Enums<'story_rating'> | null;
  /** The chapter, only while it is open. */
  copy: SharedCopy | null;
  /** True once the answers about this copy were sent; they can be sent once. */
  hasAnswered: boolean;
  answers: OwnAnswer[];
  /** The published chapter, when that is why the sharing ended and the reader may open it. */
  published: { storySlug: string; chapterCode: string } | null;
  /** The copy the reader can report, up to 14 days after it closed. */
  reportCopyId: string | null;
}

/** One answer the writer received. */
export interface ReceivedAnswer {
  id: string;
  number: number;
  question: string;
  /** Null once the answer was deleted. */
  body: string | null;
  /** For a deleted answer: until when the writer can report it. */
  reportableUntil: string | null;
}

/** One reader's answers in the writer's Inbox. */
export interface AnswersReceived {
  reader: FirstReadingPerson;
  storyTitle: string;
  place: ChapterKindPlace;
  /** The writer's own chapter, or null once it was deleted. */
  chapter: { storySlug: string; chapterCode: string } | null;
  sentAt: string;
  answers: ReceivedAnswer[];
}

/** A person in the database's JSON. */
interface PersonJson {
  handle: string;
  display_name: string;
}

/** A chapter's place in the database's JSON. */
interface PlaceJson {
  position: number;
  kind?: string | null;
  kind_number?: number | null;
}

/** The JSON first_reader_item() answers. */
interface ItemJson {
  id: string;
  state: FirstReading['state'];
  writer: PersonJson;
  story_title: string | null;
  rating: Enums<'story_rating'> | null;
  copy?: {
    id: string;
    title: string;
    chapter: PlaceJson;
    language_code: string;
    body: string;
    word_count: number;
    pictures_left_out: boolean | number;
    layout: string;
    poem_alignment: string | null;
    show_line_numbers: boolean;
    questions: string[];
  } | null;
  has_answered?: boolean;
  answers?: { id: string; question_number: number; question: string; body: string }[];
  published?: { story_slug: string; chapter_code: string } | null;
  report_copy_id?: string | null;
}

/** The JSON first_reader_answers_received() answers. */
interface ReceivedJson {
  reader: PersonJson;
  story_title: string;
  chapter: PlaceJson;
  chapter_code: string | null;
  story_slug: string | null;
  sent_at: string;
  answers: {
    id: string;
    question_number: number;
    question: string;
    state: 'shown' | 'deleted';
    body: string | null;
    reportable_until: string | null;
  }[];
}

/** Why answers could not be sent. */
export type SendingFailure = 'closed' | 'answered' | 'empty' | 'too_long' | 'html' | 'failed';

const knownFailures: readonly SendingFailure[] = [
  'closed',
  'answered',
  'empty',
  'too_long',
  'html',
];

/** A refusal to take the answers, in a form the page has words for. */
export class SendingError extends Error {
  readonly failure: SendingFailure;

  constructor(failure: SendingFailure) {
    super(`First reader answers: ${failure}`);
    this.failure = failure;
  }
}

/** A person from their JSON. */
function personFrom(row: PersonJson): FirstReadingPerson {
  return { handle: row.handle, displayName: row.display_name };
}

/** A chapter's place from its JSON. */
function placeFrom(row: PlaceJson): ChapterKindPlace {
  return kindPlaceFromRow(row, { number: row.position, lastChapterNumber: null });
}

/** The shared copy from its JSON, or null while there is none to open. */
function copyFrom(row: ItemJson['copy']): SharedCopy | null {
  if (row === null || row === undefined) return null;
  return {
    id: row.id,
    title: row.title,
    place: placeFrom(row.chapter),
    languageCode: row.language_code,
    body: row.body,
    wordCount: row.word_count,
    hasPicturesLeftOut: Boolean(row.pictures_left_out),
    layout: row.layout,
    isCentredPoem: row.poem_alignment === 'centre',
    hasLineNumbers: row.show_line_numbers,
    questions: row.questions,
  };
}

/**
 * Reads one shared chapter's JSON.
 *
 * @param data - what first_reader_item() answered
 * @returns the item, or null when it isn't the reader's or the switch is off
 */
export function firstReadingFrom(data: unknown): FirstReading | null {
  if (data === null || data === undefined) return null;
  const row = data as ItemJson;
  const published = row.published ?? null;
  return {
    id: row.id,
    state: row.state,
    writer: personFrom(row.writer),
    storyTitle: row.story_title,
    rating: row.rating,
    copy: copyFrom(row.copy),
    hasAnswered: row.has_answered === true,
    answers: (row.answers ?? []).map((answer) => ({
      id: answer.id,
      number: answer.question_number,
      question: answer.question,
      body: answer.body,
    })),
    published:
      published === null
        ? null
        : { storySlug: published.story_slug, chapterCode: published.chapter_code },
    reportCopyId: row.report_copy_id ?? null,
  };
}

/**
 * Reads one shared chapter as it may be seen now.
 *
 * @returns the item, or null when there is none for this account
 * Errors: throws when the database can't be reached.
 */
export async function fetchFirstReading(
  client: AppSupabaseClient,
  itemId: string,
): Promise<FirstReading | null> {
  const { data, error } = await client.rpc('first_reader_item', { item_id: itemId });
  if (error !== null) throw error;
  return firstReadingFrom(data);
}

/** Read or No thanks; answers the item as it is after that. */
export async function answerFirstReaderRequest(
  client: AppSupabaseClient,
  itemId: string,
  shouldRead: boolean,
): Promise<FirstReading | null> {
  const { data, error } = await client.rpc('answer_first_reader_request', {
    item_id: itemId,
    should_read: shouldRead,
  });
  if (error !== null) throw error;
  return firstReadingFrom(data);
}

/** "Stop reading": the chapter closes for this reader. */
export async function stopFirstReading(client: AppSupabaseClient, itemId: string): Promise<void> {
  const { error } = await client.rpc('leave_first_readers', { item_id: itemId });
  if (error !== null) throw error;
}

/** Sends the answers, once for each shared copy; an empty one is left out. */
export async function sendFirstReaderAnswers(
  client: AppSupabaseClient,
  itemId: string,
  copyId: string,
  answers: string[],
): Promise<FirstReading | null> {
  const { data, error } = await client.rpc('send_first_reader_answers', {
    item_id: itemId,
    read_copy_id: copyId,
    answers,
  });
  if (error !== null) {
    const reason = (error.hint ?? '').replace(/^first_readers:/, '');
    throw new SendingError(knownFailures.find((known) => known === reason) ?? 'failed');
  }
  return firstReadingFrom(data);
}

/** Deletes one answer; the reader who wrote it and the writer who got it may both do so. */
export async function deleteFirstReaderAnswer(
  client: AppSupabaseClient,
  answerId: string,
): Promise<void> {
  const { error } = await client.rpc('delete_first_reader_answer', { answer_id: answerId });
  if (error !== null) throw error;
}

/**
 * Reads the JSON of one reader's answers.
 *
 * @param data - what first_reader_answers_received() answered
 * @returns the answers, or null when none are left
 */
export function answersReceivedFrom(data: unknown): AnswersReceived | null {
  if (data === null || data === undefined) return null;
  const row = data as ReceivedJson;
  const hasChapter = row.story_slug !== null && row.chapter_code !== null;
  return {
    reader: personFrom(row.reader),
    storyTitle: row.story_title,
    place: placeFrom(row.chapter),
    chapter: hasChapter
      ? { storySlug: row.story_slug ?? '', chapterCode: row.chapter_code ?? '' }
      : null,
    sentAt: row.sent_at,
    answers: row.answers.map((answer) => ({
      id: answer.id,
      number: answer.question_number,
      question: answer.question,
      body: answer.state === 'shown' ? answer.body : null,
      reportableUntil: answer.reportable_until,
    })),
  };
}

/** Reads one reader's answers for the writer. */
export async function fetchAnswersReceived(
  client: AppSupabaseClient,
  answersId: string,
): Promise<AnswersReceived | null> {
  const { data, error } = await client.rpc('first_reader_answers_received', {
    answers_id: answersId,
  });
  if (error !== null) throw error;
  return answersReceivedFrom(data);
}
