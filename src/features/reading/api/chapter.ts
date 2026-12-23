/**
 * Reads one chapter for the reader and counts a read (story S1-E4-01a; ADR 0004).
 *
 * Who calls it: hooks/useChapter.ts, hooks/useRecordRead.ts, api/chapterPrefetch.ts and
 * api/chapterEarlyRead.ts (chapterFromAnswer, for the read sent before the library loads).
 * What it calls next: get_chapter(story_slug, chapter_code), the only way a reader reaches a
 * chapter's text. It answers nothing when the reader may not see the chapter: unpublished,
 * deleted, hidden by a moderator, rated above the reader's age or by someone either side blocks.
 * It never carries the user ID. A signed-out visitor gets only the teaser: the first whole
 * paragraphs up to 40 words and at most half the chapter (TRIAL-WALL), cut on the server (S1-E4-04). The pictures in the text come with
 * it, each with its check state (S1-E3-09); their files are read through signed addresses. So
 * do the music and video cards, each with its service and what to play (S1-E3-10).
 * record_chapter_read(story_slug, chapter_code) adds one to today's total, never who read
 * (supabase/migrations/…_s1_e4_01a_reader.sql).
 * A story in several languages (TRANSLATE-1b): the answer lists the languages with each one's
 * address for this same chapter (`editions`), and a chapter the edition doesn't have yet comes
 * back as `missingTranslation` with no text (…_translate1_01_story_editions.sql).
 */
import { embedViewsFromJson, type EmbedView } from '@/features/embeds/api/embeds';
import { pictureViewsFromJson, type PictureView } from '@/features/pictures/api/pictures';
import { chapterLayoutOf, type ChapterLayout } from '@/features/writing/api/chapters';
import type { Json } from '@/lib/database.types';
import { chapterKindOf, type ChapterKind } from '@/lib/chapter-kinds';
import type { AppSupabaseClient } from '@/lib/supabase';
import { readStoredCast, type CastMember } from '@/schemas/playCast';

import type { ReadSource } from '../lib/readSource';

import {
  editionFactsFrom,
  storyEditionsFrom,
  type EditionFacts,
  type StoryEdition,
} from './editions';

import { matureGateOf, type MatureGateAsk } from './matureGate';

/** A chapter this language edition doesn't have yet (TRANSLATE-1b; board TrMissing). */
export interface MissingTranslation {
  /** The chapter in the language the reader can read it in now. */
  original: { slug: string; languageCode: string; code: string; title: string };
  /** The unbroken run of translated chapters from chapter one ("chapters 1 to 4"); 0 for none. */
  translatedThrough: number;
  /** A classic's translator; null for a member's story (its writer translates it). */
  translatorName: string | null;
  /** The nearest earlier chapter this edition has, for "Back to chapter n"; null for none. */
  previousNumber: number | null;
}

/** The story's next scheduled chapter (CALM-6). */
export interface NextChapter {
  number: number;
  /** CHAPTER-KINDS: its kind, and its number among chapters only (null for a prologue). */
  kind: ChapterKind;
  kindNumber: number | null;
  scheduledFor: string;
  /** It is the chapter the writer marked as the last: "Last chapter Thursday". */
  isLast: boolean;
}

/** The database's JSON for the next scheduled chapter. */
export interface NextChapterRow {
  number: number;
  /** CHAPTER-KINDS: missing from answers saved before it. */
  kind?: string;
  kind_number?: number | null;
  scheduled_for: string;
  is_last: boolean;
}

/**
 * The next scheduled chapter in the app's shape.
 *
 * @param row - next_chapter from get_chapter() or get_story_page(); missing in older answers
 * @returns the chapter, or null
 */
export function nextChapterFrom(row: NextChapterRow | null | undefined): NextChapter | null {
  if (row === null || row === undefined) return null;
  return {
    number: row.number,
    kind: chapterKindOf(row.kind),
    // An answer saved before CHAPTER-KINDS numbered every chapter, so its number still holds.
    kindNumber: row.kind === undefined ? row.number : (row.kind_number ?? null),
    scheduledFor: row.scheduled_for,
    isLast: row.is_last,
  };
}

/** What a visitor meets before a 16+ or 18+ chapter's text (visitor_adult_gate(), S1-E10-15). */
export type AdultGateAsk = 'answer' | 'log_in' | 'check_log_in';

/** One chapter as the reader shows it. */
export interface ReaderChapter {
  story: {
    slug: string;
    title: string;
    /** The story's language, for the text's lang attribute (WCAG 3.1.2). */
    languageCode: string;
    writer: { displayName: string; handle: string };
    /**
     * True for a public-domain classic (story_classic_author() gave a record). The reader then
     * leaves out the date the text was loaded, which would read as a publish date (AUDIT-4), and
     * drops the copy protection, since the text is free to copy (CLASSIC-COPY; Robert, 28 Nov 2026).
     */
    isClassic: boolean;
    /** A translated classic's translator, for the full credit (FOOTER-SEO-1); null or missing otherwise. */
    translatorName?: string | null;
    /**
     * HISTDOC-1 (board B25): a classic published as a historical document, for the gate, the
     * context note above chapter 1 and the side note on every chapter; null or missing otherwise.
     * Kept as the database sent it: the lazy gate reads it with historicalDocumentOf(), so its
     * parser stays out of the reader's first download (chapterReader budget).
     */
    historicalDocument?: unknown;
  };
  /** The chapter's row ID, which the Report button sends (S1-E10-01); never a user ID. */
  id: string;
  code: string;
  title: string;
  /** Its number among the chapters readers can open (1, 2, 3…), and how many there are. */
  number: number;
  total: number;
  /**
   * CALM-6: the number of the chapter the writer marked as the last, for "Chapter 14 of 15";
   * null while no chapter is marked, and readers then see "Chapter 14" only.
   */
  lastChapterNumber: number | null;
  /**
   * CHAPTER-KINDS: what the chapter is (chapter, prologue, epilogue, …), its number among chapters
   * only (null for the unnamed kinds), and the marked last chapter counted the same way, so a
   * prologue leaves chapter one as "Chapter 1 of 12". number and lastChapterNumber stay places
   * among everything readers can open, for the arrows and the end of the story.
   */
  kind: ChapterKind;
  kindNumber: number | null;
  lastKindNumber: number | null;
  /** CHAPTER-KINDS: what the next chapter is, for "Next: Chapter 2" or "Next: Epilogue". */
  nextKind: ChapterKind;
  nextKindNumber: number | null;
  /** CALM-6: the next scheduled chapter, for "Next chapter Thursday"; null when none is. */
  nextChapter: NextChapter | null;
  previousCode: string | null;
  nextCode: string | null;
  publishedAt: string | null;
  editedAt: string | null;
  minutesToRead: number;
  isOwner: boolean;
  /** True for a signed-out visitor. */
  needsSignIn: boolean;
  /** True when body is only the teaser, for a signed-out visitor (S1-E4-04). */
  isTeaser: boolean;
  /** True when the chapter goes on after the teaser. */
  textContinues: boolean;
  /**
   * True when the writer chose "In the app only" and that applies now (S1-E3-08, GAPS-15): the
   * body is empty and the reader shows the app only notice instead (S1-E4-09).
   */
  appOnly: boolean;
  /**
   * What a visitor is asked before a 16+ or 18+ chapter's text opens (S1-E10-15; CALM-9m before
   * it); while it isn't null the body is empty and AdultQuestionNotice shows. Null when nothing is.
   */
  adultGate: AdultGateAsk | null;
  /**
   * MATURE-1 (boards B23, B23b): what the frosted mature gate asks first, for an Adult work staff
   * flagged as mature content; while it isn't null the body is empty. Null when nothing is asked.
   */
  matureGate: MatureGateAsk;
  /** True when the chapter is a poem: drawn line by line, stanza by stanza (MUST-2). */
  isPoem: boolean;
  /** How the chapter is drawn: prose, a play (names column, LAYOUTS-3) or a poem. */
  layout: ChapterLayout;
  /** For a play, the story's characters in the writer's order (LAYOUTS-3); empty otherwise. */
  playCast: CastMember[];
  /**
   * A Recipe or How-to chapter's fields (COOK-1), unread: the recipe view reads them in its own
   * lazy chunk (COOK-2b), so the reader's first download doesn't carry their schema. Missing for
   * other layouts, for a teaser and behind a gate.
   */
  layoutFields?: unknown;
  /** True when a poem's lines are centred, indents left out (LAYOUTS-4). */
  isCentredPoem: boolean;
  /** True when the writer switched a poem's line numbers on for readers (board D15). */
  hasLineNumbers: boolean;
  /** The published text as the Markdown subset (ADR 0005), or only its teaser. */
  body: string | null;
  /**
   * The pictures in that text by ID, with their check state and a signed address for those the
   * reader may see (S1-E3-09).
   */
  pictures: Record<string, PictureView>;
  /** The music and video cards in that text by ID (S1-E3-10). */
  embeds: Record<string, EmbedView>;
  /**
   * The languages the story can be read in, each with its address for this chapter; empty for a
   * story in one language (TRANSLATE-1b; Robert, 16 Nov 2026).
   */
  editions: StoryEdition[];
  /** The original language and a classic's translator, for the credit; null in one language. */
  edition: EditionFacts | null;
  /**
   * Set when this edition doesn't have the chapter yet: the page shows the notice instead of a
   * text, and id, body and the dates are empty.
   */
  missingTranslation: MissingTranslation | null;
}

/** The shape get_chapter() answers, as JSON. */
interface ChapterRow {
  story: {
    slug: string;
    title: string;
    language_code: string;
    writer: {
      display_name: string;
      handle: string;
      classic_author?: { translator_name?: string | null } | null;
    };
    /** HISTDOC-1: missing from answers saved before it. */
    historical_document?: unknown;
  };
  id: string;
  code: string;
  title: string;
  number: number;
  total: number;
  /** CALM-6: missing from answers saved before it (prefetch caches). */
  last_chapter_number?: number | null;
  /** CHAPTER-KINDS: missing from answers saved before it. */
  kind?: string;
  kind_number?: number | null;
  last_kind_number?: number | null;
  next_kind?: string | null;
  next_kind_number?: number | null;
  next_chapter?: NextChapterRow | null;
  previous_code: string | null;
  next_code: string | null;
  published_at: string | null;
  edited_at: string | null;
  minutes_to_read: number;
  is_owner: boolean;
  needs_sign_in: boolean;
  is_teaser: boolean;
  text_continues: boolean;
  /** GAPS-15: missing from answers saved before the switch existed (prefetch caches). */
  app_only?: boolean;
  /** S1-E10-15: missing from answers saved before it, which carry only needs_adult_answer. */
  adult_gate?: string | null;
  needs_adult_answer?: boolean;
  /** MATURE-1: missing from answers saved before it. */
  mature_gate?: string | null;
  is_poem?: boolean;
  /** LAYOUTS-3: missing from answers saved before it. */
  layout?: string;
  play_cast?: Json;
  /** COOK-1: a recipe's or how-to's fields, only with the whole text. */
  layout_fields?: unknown;
  poem_alignment?: string;
  /** NEWLOOK-7b (board D15): missing from answers saved before it. */
  show_line_numbers?: boolean;
  body: string | null;
  pictures?: Json;
  embeds?: Json;
  /** TRANSLATE-1a: missing from answers saved before it. */
  editions?: unknown;
  edition?: unknown;
}

/** The shape get_chapter() answers for a chapter the edition doesn't have yet. */
interface MissingChapterRow {
  missing_translation: true;
  story: ChapterRow['story'];
  number: number;
  total: number;
  original: { slug: string; language_code: string; code: string; title: string | null };
  translated_through: number;
  last_chapter_number?: number | null;
  kind?: string;
  kind_number?: number | null;
  last_kind_number?: number | null;
  translator_name: string | null;
  previous_number: number | null;
  previous_code: string | null;
  editions?: unknown;
}

/**
 * The chapter's kind and its numbers among chapters only (CHAPTER-KINDS). An answer saved before
 * the kinds (a prefetch cache) numbered every chapter, so its own numbers still hold.
 *
 * @param row - get_chapter()'s answer, either shape
 * @returns kind, kindNumber and lastKindNumber
 */
function kindFactsFrom(
  row: Pick<
    ChapterRow,
    'kind' | 'kind_number' | 'last_kind_number' | 'number' | 'last_chapter_number'
  >,
): Pick<ReaderChapter, 'kind' | 'kindNumber' | 'lastKindNumber'> {
  if (row.kind === undefined) {
    return {
      kind: 'chapter',
      kindNumber: row.number,
      lastKindNumber: row.last_chapter_number ?? null,
    };
  }
  return {
    kind: chapterKindOf(row.kind),
    kindNumber: row.kind_number ?? null,
    lastKindNumber: row.last_kind_number ?? null,
  };
}

/**
 * What the next chapter is (CHAPTER-KINDS); an answer saved before the kinds counts every chapter.
 *
 * @param row - get_chapter()'s answer
 * @returns nextKind and nextKindNumber
 */
function nextKindFrom(row: ChapterRow): Pick<ReaderChapter, 'nextKind' | 'nextKindNumber'> {
  if (row.kind === undefined) return { nextKind: 'chapter', nextKindNumber: row.number + 1 };
  return { nextKind: chapterKindOf(row.next_kind), nextKindNumber: row.next_kind_number ?? null };
}

/** The story part of an answer, in the app's shape. */
function storyFrom(story: ChapterRow['story']): ReaderChapter['story'] {
  const classicAuthor = story.writer.classic_author;
  return {
    slug: story.slug,
    title: story.title,
    languageCode: story.language_code,
    writer: { displayName: story.writer.display_name, handle: story.writer.handle },
    // A classic's record is null for a member's story, and missing from older cached answers.
    isClassic: classicAuthor !== null && classicAuthor !== undefined,
    translatorName: classicAuthor?.translator_name ?? null,
    historicalDocument: story.historical_document ?? null,
  };
}

/**
 * A "not translated yet" answer as a ReaderChapter with no text, so the page can draw the bar
 * ("Chapter 5 of 6", Read in) and the notice from one shape.
 *
 * @param row - the database's answer
 * @returns the chapter with missingTranslation set
 */
function missingChapterFrom(row: MissingChapterRow): ReaderChapter {
  return {
    story: storyFrom(row.story),
    id: '',
    code: row.original.code,
    title: row.original.title ?? '',
    number: row.number,
    total: row.total,
    lastChapterNumber: row.last_chapter_number ?? null,
    ...kindFactsFrom(row),
    nextKind: 'chapter',
    nextKindNumber: null,
    nextChapter: null,
    previousCode: row.previous_code,
    nextCode: null,
    publishedAt: null,
    editedAt: null,
    minutesToRead: 0,
    isOwner: false,
    needsSignIn: false,
    isTeaser: false,
    textContinues: false,
    appOnly: false,
    adultGate: null,
    matureGate: null,
    isPoem: false,
    layout: 'prose',
    playCast: [],
    isCentredPoem: false,
    hasLineNumbers: false,
    body: null,
    pictures: {},
    embeds: {},
    editions: storyEditionsFrom(row.editions),
    edition: null,
    missingTranslation: {
      original: {
        slug: row.original.slug,
        languageCode: row.original.language_code,
        code: row.original.code,
        title: row.original.title ?? '',
      },
      translatedThrough: row.translated_through,
      translatorName: row.translator_name,
      previousNumber: row.previous_number,
    },
  };
}

/**
 * Reads a chapter.
 *
 * @param client - the shared Supabase client
 * @param storySlug - the story's public address
 * @param chapterCode - the chapter's 8-character code
 * @returns the chapter, or null when the reader may not see it
 * Errors: throws with Supabase's message when the database can't be reached.
 */
export async function fetchChapter(
  client: AppSupabaseClient,
  storySlug: string,
  chapterCode: string,
): Promise<ReaderChapter | null> {
  // Step 1: ask get_chapter(), which decides whether this reader may see the chapter.
  const { data, error } = await client.rpc('get_chapter', {
    story_slug: storySlug,
    chapter_code: chapterCode,
  });
  if (error !== null) throw new Error(`Could not read the chapter: ${error.message}`);
  // Step 2: turn the answer into the reader's shape.
  return chapterFromAnswer(data, () => Promise.resolve(client));
}

/**
 * Reads what a visitor is asked first, from today's answers and from older cached ones.
 *
 * @param row - get_chapter()'s answer
 * @returns one of the three asks, or null when the text is there
 */
function adultGateOf(row: ChapterRow): AdultGateAsk | null {
  const asked = row.adult_gate;
  if (asked === 'answer' || asked === 'log_in' || asked === 'check_log_in') return asked;
  // An answer saved before S1-E10-15 knows only the question.
  return row.needs_adult_answer === true ? 'answer' : null;
}

/**
 * Turns get_chapter()'s answer into the reader's shape. Shared by fetchChapter() and the early
 * read in chapterEarlyRead.ts, which asks before the Supabase library has loaded.
 *
 * @param data - get_chapter()'s JSON answer; null when the reader may not see the chapter
 * @param clientForPictures - gives the Supabase client; called only when the text has pictures,
 *   because only their signed addresses need it
 * @returns the chapter, or null when the reader may not see it
 * Errors: throws when the pictures need the client and the app has no database settings.
 */
export async function chapterFromAnswer(
  data: unknown,
  clientForPictures: () => Promise<AppSupabaseClient | null>,
): Promise<ReaderChapter | null> {
  if (data === null || data === undefined) return null;
  // TRANSLATE-1b: this language edition doesn't have the chapter yet.
  if ((data as { missing_translation?: boolean }).missing_translation === true) {
    return missingChapterFrom(data as MissingChapterRow);
  }
  const row = data as ChapterRow;
  return {
    ...chapterFactsFrom(row),
    // Signed addresses for the pictures the reader may see; Storage refuses the others.
    pictures: await picturesFrom(row.pictures, clientForPictures),
    embeds: embedViewsFromJson(row.embeds),
    editions: storyEditionsFrom(row.editions),
    edition: editionFactsFrom(row.edition),
    missingTranslation: null,
  };
}

/** The chapter's own facts, everything but pictures, cards and editions. */
function chapterFactsFrom(
  row: ChapterRow,
): Omit<ReaderChapter, 'pictures' | 'embeds' | 'editions' | 'edition' | 'missingTranslation'> {
  return {
    story: storyFrom(row.story),
    id: row.id,
    code: row.code,
    title: row.title,
    number: row.number,
    total: row.total,
    lastChapterNumber: row.last_chapter_number ?? null,
    ...kindFactsFrom(row),
    ...nextKindFrom(row),
    nextChapter: nextChapterFrom(row.next_chapter),
    previousCode: row.previous_code,
    nextCode: row.next_code,
    publishedAt: row.published_at,
    editedAt: row.edited_at,
    minutesToRead: row.minutes_to_read,
    isOwner: row.is_owner,
    needsSignIn: row.needs_sign_in,
    isTeaser: row.is_teaser,
    appOnly: row.app_only === true,
    adultGate: adultGateOf(row),
    matureGate: matureGateOf(row.mature_gate),
    isPoem: row.is_poem === true,
    layout: chapterLayoutOf(row.layout),
    playCast: readStoredCast(row.play_cast),
    layoutFields: row.layout_fields ?? null,
    isCentredPoem: row.poem_alignment === 'centre',
    hasLineNumbers: row.show_line_numbers === true,
    textContinues: row.text_continues,
    body: row.body,
  };
}

/**
 * The pictures in the text, with signed addresses. Most chapters have none, and then the
 * Supabase client isn't needed at all, so an early read never waits for the library.
 *
 * @param pictures - the answer's pictures JSON
 * @param clientForPictures - gives the Supabase client
 * @returns the pictures by ID; {} for none
 * Errors: throws when there are pictures and the app has no database settings.
 */
async function picturesFrom(
  pictures: Json | undefined,
  clientForPictures: () => Promise<AppSupabaseClient | null>,
): Promise<Record<string, PictureView>> {
  // Step 1: no pictures (no JSON, or an empty object): nothing to sign.
  const hasPictures =
    typeof pictures === 'object' &&
    pictures !== null &&
    !Array.isArray(pictures) &&
    Object.keys(pictures).length > 0;
  if (!hasPictures) return {};
  // Step 2: the signed addresses come from Storage through the client.
  const client = await clientForPictures();
  if (client === null) throw new Error('The app is not connected to its database.');
  return pictureViewsFromJson(client, pictures);
}

/**
 * Adds one to today's read total for the chapter, and to the hour's and the source's (PREMIUM-4).
 *
 * @param client - the shared Supabase client
 * @param storySlug - the story's public address
 * @param chapterCode - the chapter's code
 * @param readSource - where the read started, one of six words (lib/readSource.ts)
 * @returns true when it was counted (not for the writer's own reads)
 * Errors: throws with Supabase's message when the call fails.
 */
export async function recordChapterRead(
  client: AppSupabaseClient,
  storySlug: string,
  chapterCode: string,
  readSource: ReadSource,
): Promise<boolean> {
  const { data, error } = await client.rpc('record_chapter_read', {
    story_slug: storySlug,
    chapter_code: chapterCode,
    // One of six words, never an address (PREMIUM-4, "Where reads come from").
    read_source: readSource,
  });
  if (error !== null) throw new Error(`Could not count the read: ${error.message}`);
  return data === true;
}
