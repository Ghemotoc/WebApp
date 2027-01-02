/**
 * The passage beside the landing's title (NEWLOOK-3b, board A02): one paragraph from any chapter of a
 * classic, with its title, author and chapter, and three choices for "Which story is this?" (HERO-1).
 * "Read a first chapter now" on landing pages asks for an opening instead (S1-E11-113).
 *
 * Who calls it: hooks/useLandingPassage.ts (the landing's passage panel).
 * What it calls next: landing_passage() or first_chapter_passage() (migration
 * s1_e11_113_guess_game_passages), which anyone may call, visitors included. They pick only classics
 * every country may read, and leave out the genres and tags listed in Staff › Settings. After a press
 * on "Another one" on the home page it calls game_passage() (migration
 * s1_e11_114_members_in_the_guess_game), which can also answer with a paragraph that a member agreed to
 * show; the first one never is, so member words stay out of the page that search engines read.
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
  // is_member: the name is a member's own, so it is never translated (S1-E11-114).
  choices: z
    .array(
      z.object({ title: z.string(), author: z.string(), is_member: z.boolean().default(false) }),
    )
    .default([]),
  // S1-E11-114: only a member's paragraph carries these two.
  is_member: z.boolean().default(false),
  chapter_id: z.string().nullish(),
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
  /** The chapter to report when the paragraph is a member's (S1-E11-114); null for a classic. */
  memberChapterId: string | null;
}

/**
 * Where the passage comes from: any chapter of a classic, the start of a classic's first chapter, or
 * the game, which also has paragraphs that members agreed to show.
 */
export type PassagePlace = 'anywhere' | 'opening' | 'game';

/** The database function that answers for each place. */
const passageFunctions = {
  anywhere: 'landing_passage',
  opening: 'first_chapter_passage',
  game: 'game_passage',
} as const;

/**
 * The name to show: a classic's author can be a description that reads in the page's language
 * (S1-E18-29); a member's name always stays as the member wrote it.
 */
function shownAuthor(author: string, isMember: boolean): string {
  return isMember ? author : classicAuthorName(author);
}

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
  // Step 1: ask the database, which picks at random among the stories that fit.
  const { data, error } = await client.rpc(passageFunctions[place], {
    wanted_language: language,
    ...(skipSlug === null ? {} : { skip_slug: skipSlug }),
  });
  if (error !== null) throw new Error(`Could not read a passage: ${error.message}`);
  if (data === null) return null;
  // Step 2: check the shape, then give the page its own names.
  const row = passageRowSchema.parse(data);
  return {
    passage: row.passage,
    storySlug: row.story_slug,
    storyTitle: row.story_title,
    author: shownAuthor(row.author, row.is_member),
    chapterCode: row.chapter_code,
    chapterTitle: row.chapter_title,
    choices: row.choices.map(({ title, author, is_member: isMember }) => ({
      title,
      author: shownAuthor(author, isMember),
    })),
    memberChapterId: row.is_member ? (row.chapter_id ?? null) : null,
  };
}
