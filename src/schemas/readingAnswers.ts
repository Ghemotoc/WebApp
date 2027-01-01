/**
 * What the database answers for a story's page and for one chapter (APPS-3b, ADR 0017).
 *
 * get_story_page() and get_chapter() return JSON, so the generated database types only say "json".
 * These schemas are the one written shape of those answers: the website reads its row types from
 * them, and `npm run apps:api` turns them into the apps' Kotlin classes.
 *
 * Who uses it: src/features/reading/api/storyPage.ts and chapter.ts, as types only (`import type`,
 * so the reader's script carries no zod); scripts/contracts/app-api.ts; and
 * e2e/reading-answers.spec.ts, which reads real answers from the local database through them, so a
 * migration that changes a shape fails a test.
 * What it calls next: nothing.
 *
 * Two rules keep installed apps working when the database moves on:
 * - a field added later than the function itself is optional or has a default;
 * - a value that may gain new words (a chapter's kind or layout, a mature gate, a cover's design)
 *   is plain text, because an older app must still open a page that uses a newer word.
 */
import { z } from 'zod';

import type { Database } from '../lib/database.types';
import { castMemberSchema } from './playCast';

type DatabaseEnums = Database['public']['Enums'];

// Written here, not read from ./story, because the end-to-end tests load this file without the
// website's path aliases; `satisfies` stops the build when the database's words change.
const storyRatings = [
  'all_ages',
  '13_plus',
  '16_plus',
  '18_plus',
] as const satisfies readonly DatabaseEnums['story_rating'][];
const aiDisclosures = [
  'no_ai',
  'ai_brainstorming',
  'partly_ai_written',
] as const satisfies readonly DatabaseEnums['ai_disclosure'][];

/** A whole number that fits 32 bits: every count and place in these answers does. */
const wholeNumber = () => z.int32();

/** The next scheduled chapter (next_chapter_json(), CALM-6). */
export const nextChapterAnswerSchema = z.object({
  number: wholeNumber(),
  kind: z.string().optional(),
  /** Its number among chapters only; null for a prologue and the other named kinds. */
  kind_number: wholeNumber().nullable().optional(),
  scheduled_for: z.string(),
  is_last: z.boolean(),
});

/** One language a story can be read in (story_editions_json(), TRANSLATE-1a). */
export const storyEditionAnswerSchema = z.object({
  language_code: z.string(),
  slug: z.string(),
  title: z.string(),
  is_original: z.boolean(),
  translator_name: z.string().nullable().optional(),
  is_current: z.boolean(),
  /** In the reader: this edition's address for the chapter on screen. */
  chapter_code: z.string().nullable().optional(),
});

/** What "About this edition" says (story_edition_json(), TRANSLATE-1a and 1d). */
export const editionFactsAnswerSchema = z.object({
  original_language: z.string(),
  is_original: z.boolean(),
  chapters_here: wholeNumber(),
  chapters_in_story: wholeNumber(),
  translator_name: z.string().nullable(),
  is_classic: z.boolean().optional(),
  /** public_domain, signed_licence or made_for_platform. */
  translation_rights: z.string().nullable().optional(),
});

/** A classic's real author and source (story_classic_author(), S1-E5-06). */
export const classicAuthorAnswerSchema = z.object({
  name: z.string(),
  died_year: wholeNumber().nullable(),
  /** The author's own page, /authors/<slug> (AUTHOR-1a). */
  slug: z.string().nullable().optional(),
  is_collection: z.boolean().nullable().optional(),
  source_title: z.string().nullable().optional(),
  source_url: z.string().nullable().optional(),
  translator_name: z.string().nullable().optional(),
  first_published_year: wholeNumber().nullable().optional(),
  /** national_official, regional, town or historic; null for any other work (ANTHEM-FLAGS-1). */
  anthem_kind: z.string().nullable().optional(),
  /** An official national anthem's country code, for the cover's flag. */
  anthem_flag: z.string().nullable().optional(),
  classics_count: wholeNumber().nullable().optional(),
});

/** A classic published as a historical document (historical_document_json(), HISTDOC-1). */
export const historicalDocumentAnswerSchema = z.object({
  kind: z.string(),
  year: wholeNumber().nullable(),
  /** What the work argues for, one line per interface language. */
  views: z.record(z.string(), z.string()).nullable(),
  /** The version of the acceptance wording; the database refuses an older one. */
  text_version: z.string(),
});

/** A recipe's or how-to's facts for the contents (layout_fields_summary(), COOK-4c). */
export const layoutSummaryAnswerSchema = z.object({
  total_minutes: wholeNumber().nullable().optional(),
  diet: z.array(z.string()).nullable().optional(),
  difficulty: z.string().nullable().optional(),
});

/** One chapter in the story page's list (story_page_chapters(), edition_page_chapters()). */
export const storyPageChapterAnswerSchema = z.object({
  code: z.string(),
  number: wholeNumber(),
  kind: z.string().optional(),
  kind_number: wholeNumber().nullable().optional(),
  title: z.string(),
  status: z.enum(['draft', 'scheduled', 'published']),
  published_at: z.string().nullable(),
  edited_at: z.string().nullable(),
  word_count: wholeNumber().nullable(),
  /** Only in a later language edition's list; missing means translated. */
  is_translated: z.boolean().optional(),
  layout: z.string().optional(),
  layout_summary: layoutSummaryAnswerSchema.nullable().optional(),
});

/** One of a story's moods with its names (get_story_page(), MOODS-1, APPS-3d). */
export const storyMoodAnswerSchema = z.object({
  slug: z.string(),
  name_en: z.string(),
  name_ro: z.string(),
  /** Its name by language code; missing in an answer from before S1-E18-16. */
  names: z.record(z.string(), z.string()).optional(),
});

/** The writing prompt a story was started from, with its short names by language (S1-E11-105). */
export const storyPromptAnswerSchema = z.object({
  prompt_id: z.string(),
  prompt_kind: z.string(),
  /** Only a prompt of the library: the name and number of its page (S1-E11-129). */
  address: z.string().optional(),
  names: z.record(z.string(), z.string()),
});

/** get_story_page()'s answer; the function answers null for a story this reader may not see. */
export const storyPageAnswerSchema = z.object({
  id: z.string(),
  slug: z.string(),
  title: z.string(),
  blurb: z.string(),
  language_code: z.string(),
  category_slug: z.string(),
  tags: z.array(z.string()),
  /** At most two; empty when the writer chose none. */
  moods: z.array(storyMoodAnswerSchema).default([]),
  completion_status: z.enum(['ongoing', 'completed']),
  last_chapter_number: wholeNumber().nullable().optional(),
  next_chapter: nextChapterAnswerSchema.nullable().optional(),
  comments_enabled: z.boolean(),
  /** When the writer's pause of new comments ends, while one runs (CALM-8). */
  comments_paused_until: z.string().nullable().optional(),
  cover: z.object({
    kind: z.enum(['automatic', 'drawn', 'upload']),
    design: z.string().nullable(),
    background: z.string().nullable(),
    accent: z.string().nullable(),
    style: z.string().nullable().optional(),
    title_font: z.string().nullable().optional(),
  }),
  writer: z.object({
    display_name: z.string(),
    handle: z.string(),
    bio: z.string(),
    classic_author: classicAuthorAnswerSchema.nullable(),
  }),
  first_published_at: z.string().nullable(),
  last_chapter_published_at: z.string().nullable(),
  is_owner: z.boolean(),
  is_public: z.boolean(),
  app_only: z.boolean().optional(),
  /** Hidden in the reader's country: the page opens, the chapters don't (COUNTRY-3). */
  unavailable_here: z.boolean().optional(),
  chapters: z.array(storyPageChapterAnswerSchema),
  /** Empty for a story in one language, which then shows no language switch. */
  editions: z.array(storyEditionAnswerSchema).default([]),
  edition: editionFactsAnswerSchema.nullable().optional(),
  stats: z
    .object({
      reads: wholeNumber().optional(),
      likes: wholeNumber(),
      comments: wholeNumber(),
      // S1-E20-02: readers who have it in their library; older answers leave it out.
      libraries: wholeNumber().optional(),
    })
    .optional(),
  labels: z.object({
    rating: z.enum(storyRatings),
    is_fan_fiction: z.boolean(),
    is_parody: z.boolean(),
    deals_with_abuse_or_coercion: z.boolean(),
    content_note: z.string(),
    ai_disclosure: z.enum(aiDisclosures),
    ai_undisclosed_labelled: z.boolean(),
    mature_content: z.boolean().optional(),
  }),
  /** null, or what the gate asks first: answer, age_check or log_in (MATURE-1). */
  mature_gate: z.string().nullable().optional(),
  historical_document: historicalDocumentAnswerSchema.nullable().optional(),
  /** The writing prompt the story was started from (story_prompt_json(), S1-E11-105). */
  writing_prompt: storyPromptAnswerSchema.nullable().optional(),
});

/** The story a chapter belongs to, as both of get_chapter()'s answers carry it. */
export const chapterStoryAnswerSchema = z.object({
  slug: z.string(),
  title: z.string(),
  language_code: z.string(),
  writer: z.object({
    display_name: z.string(),
    handle: z.string(),
    /** Set for a public-domain classic, whose text is free to copy. */
    classic_author: classicAuthorAnswerSchema.nullable().optional(),
  }),
  historical_document: historicalDocumentAnswerSchema.nullable().optional(),
});

/** A picture in a chapter's text (picture_state_json(), S1-E3-09). */
export const pictureStateAnswerSchema = z.object({
  /** visible, checking, waiting_for_person or removed. */
  state: z.string(),
  /** Where the file is; null when this reader may not see it. */
  bucket: z.string().nullable(),
  path: z.string().nullable(),
});

/** A music or video card in a chapter's text (embed_json(), S1-E3-10). */
export const embedStateAnswerSchema = z.object({
  /** visible or removed; a removed card carries nothing else. */
  state: z.string(),
  service: z.string().nullable().optional(),
  media_path: z.string().nullable().optional(),
  title: z.string().nullable().optional(),
  author_name: z.string().nullable().optional(),
});

/** get_chapter()'s answer for a chapter the reader can open, whole, as a teaser or gated. */
export const chapterAnswerSchema = z.object({
  story: chapterStoryAnswerSchema,
  id: z.string(),
  code: z.string(),
  title: z.string(),
  /** Its place among everything readers can open, for the arrows; "Chapter n" is kind_number. */
  number: wholeNumber(),
  total: wholeNumber(),
  last_chapter_number: wholeNumber().nullable().optional(),
  kind: z.string().optional(),
  kind_number: wholeNumber().nullable().optional(),
  last_kind_number: wholeNumber().nullable().optional(),
  next_kind: z.string().nullable().optional(),
  next_kind_number: wholeNumber().nullable().optional(),
  next_chapter: nextChapterAnswerSchema.nullable().optional(),
  previous_code: z.string().nullable(),
  next_code: z.string().nullable(),
  published_at: z.string().nullable(),
  edited_at: z.string().nullable(),
  minutes_to_read: wholeNumber(),
  is_owner: z.boolean().nullable(),
  needs_sign_in: z.boolean(),
  /** True when body is only the start, for a signed-out visitor. */
  is_teaser: z.boolean(),
  text_continues: z.boolean(),
  app_only: z.boolean().optional(),
  /** What a visitor is asked before a 16+ or 18+ text: answer, log_in or check_log_in (S1-E10-15). */
  adult_gate: z.string().nullable().optional(),
  needs_adult_answer: z.boolean().optional(),
  mature_gate: z.string().nullable().optional(),
  is_poem: z.boolean().optional(),
  /** prose, poem, play, recipe or how_to. */
  layout: z.string().optional(),
  play_cast: z.array(castMemberSchema).default([]),
  /** A recipe's or how-to's fields, read with the layout's own schema (layoutFields.ts). */
  layout_fields: z.unknown().optional(),
  poem_alignment: z.string().optional(),
  show_line_numbers: z.boolean().optional(),
  /** The text as the Markdown subset (ADR 0005); empty behind a gate. */
  body: z.string().nullable(),
  pictures: z.record(z.string(), pictureStateAnswerSchema).default({}),
  embeds: z.record(z.string(), embedStateAnswerSchema).default({}),
  editions: z.array(storyEditionAnswerSchema).default([]),
  edition: editionFactsAnswerSchema.nullable().optional(),
});

/** get_chapter()'s answer for a chapter this language edition doesn't have yet (TRANSLATE-1b). */
export const missingTranslationAnswerSchema = z.object({
  missing_translation: z.literal(true),
  story: chapterStoryAnswerSchema,
  number: wholeNumber(),
  total: wholeNumber(),
  original: z.object({
    slug: z.string(),
    language_code: z.string(),
    code: z.string(),
    title: z.string().nullable(),
  }),
  /** The unbroken run of translated chapters from chapter one; 0 for none. */
  translated_through: wholeNumber(),
  last_chapter_number: wholeNumber().nullable().optional(),
  kind: z.string().optional(),
  kind_number: wholeNumber().nullable().optional(),
  last_kind_number: wholeNumber().nullable().optional(),
  translator_name: z.string().nullable(),
  previous_number: wholeNumber().nullable(),
  previous_code: z.string().nullable(),
  editions: z.array(storyEditionAnswerSchema).default([]),
});

/** The answers as they arrive: a field with a default may still be missing. */
export type StoryPageAnswer = z.input<typeof storyPageAnswerSchema>;
export type ClassicAuthorAnswer = z.input<typeof classicAuthorAnswerSchema>;
export type NextChapterAnswer = z.input<typeof nextChapterAnswerSchema>;
export type ChapterAnswer = z.input<typeof chapterAnswerSchema>;
export type MissingTranslationAnswer = z.input<typeof missingTranslationAnswerSchema>;
