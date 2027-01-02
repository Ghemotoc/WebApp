/**
 * Reads, makes and saves the signed-in writer's chapters (story S1-E3-02a).
 *
 * Who calls it: the hooks in src/features/writing/hooks/ (useChapterDraft, useAutosave) and
 * useNewStoryForm (chapter one right after the story).
 * What it calls next: Supabase.
 * - Reading a chapter for the editor: the chapters table through chapters_select_own (a writer
 *   reads only their own rows), with the story it belongs to.
 * - Making a chapter: create_chapter(story_slug) → {outcome: ok, code, position} | not_active
 *   | not_found.
 * - Saving the draft: save_chapter_draft(code, title, body, expected_version) → {status: saved,
 *   version, saved_at, word_count} | conflict | not_active | not_found.
 * - Publishing (S1-E3-03): publish_chapter, update_published_chapter, unpublish_chapter,
 *   schedule_chapter(code, publish_at, as_last) and cancel_schedule, each answering
 *   {outcome: ok | …}. The last-chapter mark (CALM-6) is in lastChapter.ts.
 * - The kind (CHAPTER-KINDS): set_chapter_kind(code, kind) → ok | unknown_kind | not_found.
 * Readers never read these rows: they go through get_chapter() (S1-E4-01a, ADR 0004).
 */
import { chapterKindOf, type ChapterKind } from '@/lib/chapter-kinds';
import type { Database } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';
import type { ChapterDraftInput } from '@/schemas/chapter';
import type { StoryRating } from '@/schemas/story';

/** A chapter's status as stored. */
export type ChapterStatus = Database['public']['Enums']['chapter_status'];

/** One of the writer's own chapters, as the editor loads it. */
export interface MyChapter {
  id: string;
  code: string;
  position: number;
  draftTitle: string;
  draftBody: string;
  draftVersion: number;
  draftSavedAt: string | null;
  status: ChapterStatus;
  wordCount: number;
  /**
   * The story: categorySlug says whether Recipe is on offer (COOK-2); the genres and the language
   * say whether it is a song or an audio drama, and in which words (S1-E3-27, S1-E3-26).
   */
  story: {
    slug: string;
    title: string;
    categorySlug: string | null;
    genreSlugs: string[];
    languageCode: string;
  };
  /** The published copy readers see (S1-E3-03); null until first published. */
  publishedTitle: string | null;
  publishedBody: string | null;
  /** When it was last put live, and when it goes live if scheduled (S1-E3-03). */
  lastPublishedAt: string | null;
  scheduledFor: string | null;
  /** How the chapter is written and drawn: prose, play, poem, recipe or how_to (LAYOUTS-1, COOK-1). */
  layout: ChapterLayout;
  /** A recipe's or how-to's fields in the draft, as stored (COOK-1); null for other layouts. */
  draftLayoutFields: unknown;
  /** How a poem's lines sit: left, indents kept, or centre (LAYOUTS-4, board D15). */
  poemAlignment: PoemAlignment;
  /** True when readers see a poem's line numbers (board D15, NEWLOOK-7b). */
  showLineNumbers: boolean;
  /** A poem's own rating, never lower than the book's; null for the book's (board D15). */
  ownRating: StoryRating | null;
  /** CHAPTER-KINDS: what the chapter is: a numbered chapter, a prologue, an epilogue, … */
  kind: ChapterKind;
  /**
   * The number it has, or would have, as a chapter: the live chapters of the kind "chapter" before
   * it, plus one. The editor says "Chapter 3" with it, or the kind's name for a prologue.
   */
  numberAsChapter: number;
}

/**
 * The layouts a chapter can have (LAYOUTS-1; COOK-1 added recipe and how_to; the database's
 * chapters_layout_known). Recipe and How-to are offered only in Non-fiction stories while the
 * recipe_templates flag is on (offeredLayouts()).
 */
export const chapterLayouts = ['prose', 'play', 'script', 'poem', 'recipe', 'how_to'] as const;
export type ChapterLayout = (typeof chapterLayouts)[number];

/** The layouts every story offers (LAYOUTS-1). */
export const writtenLayouts = [
  'prose',
  'play',
  'script',
  'poem',
] as const satisfies readonly ChapterLayout[];

/** The category slug of Non-fiction, the one category whose stories may hold recipes (COOK-1). */
export const NONFICTION_CATEGORY_SLUG = 'nonfiction_essays';

/**
 * The layouts the editor's choice offers for a chapter: the three written layouts, plus Recipe
 * and How-to (COOK-3a) in a Non-fiction story while recipe_templates is on (Robert, 13 Dec 2026;
 * set_chapter_layout() refuses the same). A chapter already in a layout keeps it on offer, so
 * the choice always shows where it stands.
 *
 * @param options - the story's category, whether the flag is on and the chapter's layout
 * @returns the layouts, in the choice's order
 */
export function offeredLayouts(options: {
  categorySlug: string | null;
  recipesOn: boolean;
  current: ChapterLayout;
}): ChapterLayout[] {
  const offered: ChapterLayout[] = [...writtenLayouts];
  const isNonfiction = options.categorySlug === NONFICTION_CATEGORY_SLUG;
  const isTemplateOn = options.recipesOn && isNonfiction;
  if (isTemplateOn || options.current === 'recipe') offered.push('recipe');
  if (isTemplateOn || options.current === 'how_to') offered.push('how_to');
  return offered;
}

/**
 * Reads a stored layout, treating anything unknown as prose (the column's default).
 *
 * @param value - chapters.layout as the database answers it
 * @returns one of the five layouts
 */
export function chapterLayoutOf(value: string | null | undefined): ChapterLayout {
  return chapterLayouts.find((layout) => layout === value) ?? 'prose';
}

/** A poem's two alignments (LAYOUTS-4; the database's chapters_poem_alignment_known). */
export const poemAlignments = ['left', 'centre'] as const;
export type PoemAlignment = (typeof poemAlignments)[number];

/**
 * Reads a stored poem alignment, treating anything unknown as left (the column's default).
 *
 * @param value - chapters.poem_alignment as the database answers it
 * @returns left or centre
 */
export function poemAlignmentOf(value: string | null | undefined): PoemAlignment {
  return poemAlignments.find((alignment) => alignment === value) ?? 'left';
}

/** What create_chapter() answers. */
export type CreateChapterResult =
  | { outcome: 'ok'; code: string; position: number }
  | { outcome: 'not_active' }
  | { outcome: 'not_found' };

/** What save_chapter_draft() answers. */
export type SaveDraftResult =
  | { status: 'saved'; version: number; savedAt: string; wordCount: number }
  | { status: 'conflict'; version: number; savedAt: string | null }
  | { status: 'not_active' }
  | { status: 'not_found' };

/**
 * Reads one of the writer's own chapters by its code.
 *
 * @param client - the shared Supabase client
 * @param code - the chapter's 8-character address part
 * @returns the chapter with its story, or null when the writer has no live chapter at that code
 * Errors: throws with Supabase's message when the database can't be reached.
 */
export async function fetchMyChapter(
  client: AppSupabaseClient,
  code: string,
): Promise<MyChapter | null> {
  const { data, error } = await client
    .from('chapters')
    .select(
      'id, code, position, story_id, kind, draft_title, draft_body, draft_version, draft_saved_at, status, word_count, published_title, published_body, last_published_at, scheduled_for, layout, poem_alignment, show_line_numbers, own_rating, draft_layout_fields, stories!inner(slug, title, genre_slugs, language_code, categories(slug))',
    )
    .eq('code', code)
    .is('deleted_at', null)
    .maybeSingle();
  if (error !== null) throw new Error(`Could not read the chapter: ${error.message}`);
  if (data === null) return null;
  const numberAsChapter = await chapterNumberAt(client, data.story_id, data.position);
  return {
    id: data.id,
    code: data.code,
    position: data.position,
    draftTitle: data.draft_title,
    draftBody: data.draft_body,
    draftVersion: data.draft_version,
    draftSavedAt: data.draft_saved_at,
    status: data.status,
    wordCount: data.word_count,
    story: {
      slug: data.stories.slug,
      title: data.stories.title,
      categorySlug: data.stories.categories?.slug ?? null,
      genreSlugs: data.stories.genre_slugs,
      languageCode: data.stories.language_code,
    },
    publishedTitle: data.published_title,
    publishedBody: data.published_body,
    lastPublishedAt: data.last_published_at,
    scheduledFor: data.scheduled_for,
    layout: chapterLayoutOf(data.layout),
    draftLayoutFields: data.draft_layout_fields,
    poemAlignment: poemAlignmentOf(data.poem_alignment),
    showLineNumbers: data.show_line_numbers,
    ownRating: data.own_rating,
    kind: chapterKindOf(data.kind),
    numberAsChapter,
  };
}

/**
 * The number a chapter at a place has, or would have, as a chapter (CHAPTER-KINDS): the writer's
 * live chapters of the kind "chapter" before it, plus one. Drafts count, as the editor numbers
 * every live chapter.
 *
 * @param client - the shared Supabase client
 * @param storyId - the story
 * @param position - the chapter's place in it
 * @returns the number
 * Errors: throws with Supabase's message when the database can't be reached.
 */
async function chapterNumberAt(
  client: AppSupabaseClient,
  storyId: string,
  position: number,
): Promise<number> {
  const { count, error } = await client
    .from('chapters')
    .select('id', { count: 'exact', head: true })
    .eq('story_id', storyId)
    .eq('kind', 'chapter')
    .lt('position', position)
    .is('deleted_at', null);
  if (error !== null) throw new Error(`Could not number the chapter: ${error.message}`);
  return (count ?? 0) + 1;
}

/**
 * Changes what the writer's own chapter is: a numbered chapter, a prologue, an epilogue or another
 * kind (CHAPTER-KINDS). The words stay as they are.
 *
 * @param client - the shared Supabase client
 * @param code - the chapter's code
 * @param kind - one of chapterKinds
 * @returns 'ok', or 'not_found' when the writer has no live chapter of an original at that code
 * Errors: throws when the database can't be reached or answers something unexpected.
 */
export async function setChapterKind(
  client: AppSupabaseClient,
  code: string,
  kind: ChapterKind,
): Promise<'ok' | 'not_found'> {
  const { data, error } = await client.rpc('set_chapter_kind', {
    chapter_code: code,
    chapter_kind: kind,
  });
  if (error !== null) throw new Error(`Could not change the kind of chapter: ${error.message}`);
  if (data === 'ok' || data === 'not_found') return data;
  throw new Error(`Unexpected answer from set_chapter_kind: ${JSON.stringify(data)}`);
}

/**
 * Changes the layout of the writer's own chapter (LAYOUTS-1). Only how the words are written and
 * drawn changes; the words stay as they are.
 *
 * @param client - the shared Supabase client
 * @param code - the chapter's code
 * @param layout - prose, play or poem
 * @returns 'ok', or 'not_found' when the writer has no live chapter at that code
 * Errors: throws when the database can't be reached or answers something unexpected.
 */
export async function setChapterLayout(
  client: AppSupabaseClient,
  code: string,
  layout: ChapterLayout,
): Promise<'ok' | 'not_found'> {
  const { data, error } = await client.rpc('set_chapter_layout', {
    chapter_code: code,
    chapter_layout: layout,
  });
  if (error !== null) throw new Error(`Could not change the layout: ${error.message}`);
  if (data === 'ok' || data === 'not_found') return data;
  throw new Error(`Unexpected answer from set_chapter_layout: ${JSON.stringify(data)}`);
}

/**
 * Changes how the lines of the writer's own poem sit, left or centre (LAYOUTS-4). The words stay
 * as they are.
 *
 * @param client - the shared Supabase client
 * @param code - the chapter's code
 * @param alignment - left or centre
 * @returns 'ok', or 'not_found' when the writer has no live chapter at that code
 * Errors: throws when the database can't be reached or answers something unexpected.
 */
export async function setChapterPoemAlignment(
  client: AppSupabaseClient,
  code: string,
  alignment: PoemAlignment,
): Promise<'ok' | 'not_found'> {
  const { data, error } = await client.rpc('set_chapter_poem_alignment', {
    chapter_code: code,
    alignment,
  });
  if (error !== null) throw new Error(`Could not change the alignment: ${error.message}`);
  if (data === 'ok' || data === 'not_found') return data;
  throw new Error(`Unexpected answer from set_chapter_poem_alignment: ${JSON.stringify(data)}`);
}

/**
 * Switches a poem's line numbers on or off for readers (board D15, NEWLOOK-7b). The editor
 * always shows them; this decides only what readers see.
 *
 * @param client - the shared Supabase client
 * @param code - the chapter's code
 * @param isOn - true to show every fifth line's number to readers
 * @returns 'ok', or 'not_found' when the writer has no live chapter at that code
 * Errors: throws when the database can't be reached or answers something unexpected.
 */
export async function setChapterLineNumbers(
  client: AppSupabaseClient,
  code: string,
  isOn: boolean,
): Promise<'ok' | 'not_found'> {
  const { data, error } = await client.rpc('set_chapter_line_numbers', {
    chapter_code: code,
    is_on: isOn,
  });
  if (error !== null) throw new Error(`Could not change the line numbers: ${error.message}`);
  if (data === 'ok' || data === 'not_found') return data;
  throw new Error(`Unexpected answer from set_chapter_line_numbers: ${JSON.stringify(data)}`);
}

/** What changing a chapter's own rating can answer; the last is ADULT-18a's age rule. */
const chapterRatingOutcomes = ['ok', 'below_book', 'not_found', 'too_high_for_age'] as const;
export type ChapterRatingOutcome = (typeof chapterRatingOutcomes)[number];

/**
 * Gives a poem its own rating, the same as the book or higher (board D15, NEWLOOK-7b). Passing
 * the book's own rating means "Same as the book": the database then stores none, so the poem
 * follows the book if the book's rating changes later.
 *
 * @param client - the shared Supabase client
 * @param code - the chapter's code
 * @param rating - the poem's rating
 * @returns 'ok', 'below_book' when it is lower than the book's, 'not_found', or 'too_high_for_age'
 *   when the writer's age doesn't allow it (ADULT-18a)
 * Errors: throws when the database can't be reached or answers something unexpected.
 */
export async function setChapterRating(
  client: AppSupabaseClient,
  code: string,
  rating: StoryRating,
): Promise<ChapterRatingOutcome> {
  const { data, error } = await client.rpc('set_chapter_rating', {
    chapter_code: code,
    new_rating: rating,
  });
  if (error !== null) throw new Error(`Could not change the rating: ${error.message}`);
  const outcome = chapterRatingOutcomes.find((known) => known === data);
  if (outcome !== undefined) return outcome;
  throw new Error(`Unexpected answer from set_chapter_rating: ${JSON.stringify(data)}`);
}

/**
 * Adds an empty chapter at the end of the writer's own story.
 *
 * @param client - the shared Supabase client
 * @param storySlug - the story's public address
 * @returns the new chapter's code and number, or why it couldn't be made
 * Errors: throws when the database can't be reached or answers something unexpected.
 */
export async function createChapter(
  client: AppSupabaseClient,
  storySlug: string,
): Promise<CreateChapterResult> {
  const { data, error } = await client.rpc('create_chapter', { story_slug: storySlug });
  if (error !== null) throw new Error(`Could not add the chapter: ${error.message}`);
  const answer = data as { outcome?: string; code?: string; position?: number } | null;
  if (
    answer?.outcome === 'ok' &&
    typeof answer.code === 'string' &&
    typeof answer.position === 'number'
  ) {
    return { outcome: 'ok', code: answer.code, position: answer.position };
  }
  if (answer?.outcome === 'not_active' || answer?.outcome === 'not_found') {
    return { outcome: answer.outcome };
  }
  throw new Error(`Unexpected answer from create_chapter: ${JSON.stringify(answer)}`);
}

/**
 * Saves the draft of the writer's own chapter (the autosave).
 *
 * @param client - the shared Supabase client
 * @param code - the chapter's code
 * @param draft - the checked title, body and the version the editor started from
 * @returns saved (with the new version and time), conflict (another device saved first),
 *   not_active or not_found
 * Errors: throws when the database refuses the text (a mistake the schema should have caught)
 *   or can't be reached.
 */
export async function saveChapterDraft(
  client: AppSupabaseClient,
  code: string,
  draft: ChapterDraftInput,
): Promise<SaveDraftResult> {
  const { data, error } = await client.rpc('save_chapter_draft', {
    chapter_code: code,
    title: draft.title,
    body: draft.body,
    expected_version: draft.expectedVersion,
  });
  if (error !== null) throw new Error(`Could not save the chapter: ${error.message}`);
  return toSaveDraftResult(data);
}

/** The JSON shape save_chapter_draft() answers. */
interface SaveDraftAnswer {
  status?: string;
  version?: number;
  saved_at?: string | null;
  word_count?: number;
}

/** The error for an answer the editor doesn't know. */
function unexpectedAnswer(answer: unknown): Error {
  return new Error(`Unexpected answer from save_chapter_draft: ${JSON.stringify(answer)}`);
}

/** A "saved" answer: the new version, the time and the word count. */
function savedResult(answer: SaveDraftAnswer): SaveDraftResult {
  if (typeof answer.version !== 'number' || typeof answer.saved_at !== 'string') {
    throw unexpectedAnswer(answer);
  }
  return {
    status: 'saved',
    version: answer.version,
    savedAt: answer.saved_at,
    wordCount: answer.word_count ?? 0,
  };
}

/** A "conflict" answer: the version the server has, and when it was saved. */
function conflictResult(answer: SaveDraftAnswer): SaveDraftResult {
  if (typeof answer.version !== 'number') throw unexpectedAnswer(answer);
  return { status: 'conflict', version: answer.version, savedAt: answer.saved_at ?? null };
}

/**
 * Reads the function's JSON answer into the four shapes the editor knows.
 *
 * @param data - the function's answer
 * @returns the result
 * Errors: throws on anything else.
 */
export function toSaveDraftResult(data: unknown): SaveDraftResult {
  const answer = (data ?? {}) as SaveDraftAnswer;
  switch (answer.status) {
    case 'saved':
      return savedResult(answer);
    case 'conflict':
      return conflictResult(answer);
    case 'not_active':
    case 'not_found':
      return { status: answer.status };
    default:
      throw unexpectedAnswer(answer);
  }
}

/** What the publishing functions answer (S1-E3-03). */
export type ChapterActionOutcome =
  | 'ok'
  | 'not_active'
  | 'not_found'
  | 'empty'
  | 'wrong_state'
  | 'bad_time'
  // A translated chapter can't go live before its original does (TRANSLATE-1).
  | 'original_not_published'
  // CALM-6: the last-chapter mark refused, a later chapter is already out or scheduled.
  | 'not_last'
  // An 18+ chapter by a writer under 18, in a story others can open (ADULT-18a).
  | 'adult_needs_18';

/** The publishing functions, each taking the chapter's code. */
type ChapterAction =
  'publish_chapter' | 'update_published_chapter' | 'unpublish_chapter' | 'cancel_schedule';

/** The outcomes the screen knows; anything else is a fault. */
const knownOutcomes: readonly string[] = [
  'ok',
  'not_active',
  'not_found',
  'empty',
  'wrong_state',
  'bad_time',
  'original_not_published',
  'not_last',
  'adult_needs_18',
];

/**
 * Reads a publishing function's answer.
 *
 * @param data - the JSON answer
 * @returns the outcome
 * Errors: throws on anything else.
 */
export function toActionOutcome(data: unknown): ChapterActionOutcome {
  const outcome = (data as { outcome?: string } | null)?.outcome;
  if (outcome !== undefined && knownOutcomes.includes(outcome))
    return outcome as ChapterActionOutcome;
  throw new Error(`Unexpected answer from a chapter action: ${JSON.stringify(data)}`);
}

/**
 * Runs one of the publishing actions on the writer's own chapter (S1-E3-03).
 *
 * @param client - the shared Supabase client
 * @param action - publish, update the published copy, unpublish, or cancel the schedule
 * @param code - the chapter's code
 * @returns the outcome
 * Errors: throws when the database can't be reached.
 */
export async function runChapterAction(
  client: AppSupabaseClient,
  action: ChapterAction,
  code: string,
): Promise<ChapterActionOutcome> {
  const { data, error } = await client.rpc(action, { chapter_code: code });
  if (error !== null) throw new Error(`Could not change the chapter: ${error.message}`);
  return toActionOutcome(data);
}

/**
 * Schedules the writer's own chapter for a moment (S1-E3-03; the screen turns the Romania date
 * and time into the moment, Q7).
 *
 * @param client - the shared Supabase client
 * @param code - the chapter's code
 * @param publishAt - when it goes live
 * @param choices - the dialog's two switches: asLast, true when the writer turned on "This is the
 *   last chapter" (CALM-6, off unless given); tellFollowers, true while "Tell followers" is on
 *   (board D06, on unless given)
 * @returns the outcome; 'bad_time' when it isn't in the future or is more than a year ahead,
 *   'not_last' when a later chapter is already out or scheduled
 * Errors: throws when the database can't be reached.
 */
export async function scheduleChapter(
  client: AppSupabaseClient,
  code: string,
  publishAt: Date,
  choices: { asLast?: boolean; tellFollowers?: boolean } = {},
): Promise<ChapterActionOutcome> {
  const { data, error } = await client.rpc('schedule_chapter', {
    chapter_code: code,
    publish_at: publishAt.toISOString(),
    as_last: choices.asLast ?? false,
    // Board D06: kept with the chapter until its time comes.
    tell_followers: choices.tellFollowers ?? true,
  });
  if (error !== null) throw new Error(`Could not schedule the chapter: ${error.message}`);
  return toActionOutcome(data);
}
