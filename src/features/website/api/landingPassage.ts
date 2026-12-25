/**
 * The passage beside the landing's title (NEWLOOK-3b, board A02): one paragraph from any chapter of a
 * classic, with its title, author and chapter, and three choices for "Which story is this?" (HERO-1).
 * "Read a first chapter now" on landing pages asks for an opening instead (S1-E11-113).
 *
 * Who calls it: hooks/useLandingPassage.ts (the landing's passage panel).
 * What it calls next: landing_passage() or first_chapter_passage() (migration
 * s1_e11_113_guess_game_passages), which anyone may call, visitors included. They pick only classics
 * every country may read, and leave out the genres and tags listed in Staff › Settings.
 */
import { z } from 'zod';

import { classicAuthorName } from '@/lib/classicAuthorName';
import type { AppSupabaseClient } from '@/lib/supabase';

/** The answer's shape, checked before the page uses it. */
const passageRowSchema = z.object({
  passage: z.string(),
  story_slug: z.string(),
  story_title: z.string(),
  author: z.string(),
  chapter_code: z.string(),
  chapter_title: z.string(),
  // HERO-1: the passage's story and up to two others, in random order. Older answers had none.
  choices: z.array(z.object({ title: z.string(), author: z.string() })).default([]),
});

/** One answer to "Which story is this?": a title and its author. */
export interface LandingPassageChoice {
  title: string;
  author: string;
}

/** One passage and where it comes from. */
export interface LandingPassage {
  passage: string;
  storySlug: string;
  storyTitle: string;
  author: string;
  chapterCode: string;
  chapterTitle: string;
  /** The choices for the guess, in the order shown (A, B, C); fewer than three means no guess. */
  choices: LandingPassageChoice[];
}

/** Where in the work the passage comes from: any chapter, or the start of the first one. */
export type PassagePlace = 'anywhere' | 'opening';

/** What to ask the database for. */
export interface PassageRequest {
  /** The interface language; a classic in it comes first, else one in English. */
  language: string;
  /** The story shown now, so "Another passage" moves on; null for the first one. */
  skipSlug: string | null;
  /** Any chapter for the guess, the opening for "Read a first chapter now". */
  place: PassagePlace;
}

/**
 * Reads one passage.
 *
 * @param client - the shared Supabase client
 * @param request - the language, the story to skip and where in the work to look
 * @returns the passage, or null when no classic fits (the panel then stays away)
 * @throws when the read fails or the answer has another shape
 */
export async function fetchLandingPassage(
  client: AppSupabaseClient,
  { language, skipSlug, place }: PassageRequest,
): Promise<LandingPassage | null> {
  // Step 1: ask the database, which picks at random among the classics that fit.
  const databaseFunction = place === 'opening' ? 'first_chapter_passage' : 'landing_passage';
  const { data, error } = await client.rpc(databaseFunction, {
    wanted_language: language,
    ...(skipSlug === null ? {} : { skip_slug: skipSlug }),
  });
  if (error !== null) throw new Error(`Could not read a passage: ${error.message}`);
  if (data === null) return null;
  // Step 2: check the shape, then give the page its own names. Every passage is a classic's, so a
  // description in the author's place reads in the page's language (S1-E18-29).
  const row = passageRowSchema.parse(data);
  return {
    passage: row.passage,
    storySlug: row.story_slug,
    storyTitle: row.story_title,
    author: classicAuthorName(row.author),
    chapterCode: row.chapter_code,
    chapterTitle: row.chapter_title,
    choices: row.choices.map(({ title, author }) => ({
      title,
      author: classicAuthorName(author),
    })),
  };
}
