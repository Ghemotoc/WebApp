/**
 * guessGame: a writer's own paragraphs in "Guess the title" on the home page (S1-E11-114).
 *
 * Who calls it: hooks/useGuessGame.ts.
 * What it calls next: my_guess_game(), my_guess_game_paragraphs(), save_my_guess_game_picks() and
 * stop_my_guess_game() (migration s1_e11_114_members_in_the_guess_game). The database decides who may
 * pick and what can be picked; these functions only pass the answers on.
 */
import { z } from 'zod';

import type { AppSupabaseClient } from '@/lib/supabase';

/** How many paragraphs of a story can be in the game. The database holds the same limit. */
export const pickLimit = 3;

/** One paragraph, told apart by its chapter and a fingerprint of its words. */
export interface GuessGameParagraph {
  chapterCode: string;
  paragraphKey: string;
  passage: string;
}

/** A chapter that has paragraphs to pick. */
export interface GuessGameChapter {
  code: string;
  title: string;
  position: number;
}

/** What the settings row and the page need to know. */
export interface GuessGameStory {
  /** ready; too_short: no paragraph is a tenth of the story yet; not_now: the story can't show. */
  state: 'ready' | 'too_short' | 'not_now';
  /** How many paragraphs are in the game now. */
  picked: number;
  /** When the writer first said yes, or null before that. */
  since: string | null;
  /** How many left the game because their chapter changed. */
  left: number;
  chapters: GuessGameChapter[];
  picks: GuessGameParagraph[];
}

/** The answer of my_guess_game(), checked before the page uses it. */
const storySchema = z.object({
  state: z.enum(['ready', 'too_short', 'not_now']),
  picked: z.number(),
  since: z.string().nullable(),
  left: z.number(),
  chapters: z.array(z.object({ code: z.string(), title: z.string(), position: z.number() })),
  picks: z.array(
    z.object({ chapter_code: z.string(), paragraph_key: z.string(), passage: z.string() }),
  ),
});

/** Why a yes wasn't saved, as the database answers it. */
export type GuessGameRefusal = 'not_available' | 'pick_one_to_three' | 'paragraph_changed';

const saveSchema = z.object({
  outcome: z.enum(['ok', 'not_available', 'pick_one_to_three', 'paragraph_changed']),
});

/**
 * Reads what one own story has in the game.
 *
 * @param client - the shared Supabase client
 * @param storySlug - the writer's story
 * @returns the state, or null when the choice isn't there for this writer and story
 * @throws when the read fails or the answer has another shape
 */
export async function fetchGuessGame(
  client: AppSupabaseClient,
  storySlug: string,
): Promise<GuessGameStory | null> {
  const { data, error } = await client.rpc('my_guess_game', { story_slug: storySlug });
  if (error !== null) throw new Error(`Could not read the game's choice: ${error.message}`);
  if (data === null) return null;
  const { picks, ...story } = storySchema.parse(data);
  return {
    ...story,
    picks: picks.map((pick) => ({
      chapterCode: pick.chapter_code,
      paragraphKey: pick.paragraph_key,
      passage: pick.passage,
    })),
  };
}

/**
 * Reads the paragraphs of one chapter that can be picked, in reading order.
 *
 * @param client - the shared Supabase client
 * @param storySlug - the writer's story
 * @param chapterCode - the chapter
 * @returns the paragraphs; none when the chapter has nothing that fits
 * @throws when the read fails
 */
export async function fetchGuessGameParagraphs(
  client: AppSupabaseClient,
  storySlug: string,
  chapterCode: string,
): Promise<GuessGameParagraph[]> {
  const { data, error } = await client.rpc('my_guess_game_paragraphs', {
    story_slug: storySlug,
    chapter_code: chapterCode,
  });
  if (error !== null) throw new Error(`Could not read the paragraphs: ${error.message}`);
  return data.map((row) => ({
    chapterCode,
    paragraphKey: row.paragraph_key,
    passage: row.passage,
  }));
}

/**
 * Saves the writer's yes to the paragraphs picked. It replaces the story's earlier picks.
 *
 * @param client - the shared Supabase client
 * @param storySlug - the writer's story
 * @param picks - one to three paragraphs; only their fingerprints are sent, never the words
 * @returns null when saved, else why it wasn't
 * @throws when the call fails
 */
export async function saveGuessGamePicks(
  client: AppSupabaseClient,
  storySlug: string,
  picks: GuessGameParagraph[],
): Promise<GuessGameRefusal | null> {
  const { data, error } = await client.rpc('save_my_guess_game_picks', {
    story_slug: storySlug,
    picks: picks.map(({ chapterCode, paragraphKey }) => ({
      chapter_code: chapterCode,
      paragraph_key: paragraphKey,
    })),
  });
  if (error !== null) throw new Error(`Could not save the paragraphs: ${error.message}`);
  const { outcome } = saveSchema.parse(data);
  return outcome === 'ok' ? null : outcome;
}

/**
 * Takes the story's paragraphs out of the game at once.
 *
 * @param client - the shared Supabase client
 * @param storySlug - the writer's story
 * @throws when the call fails
 */
export async function stopGuessGame(client: AppSupabaseClient, storySlug: string): Promise<void> {
  const { error } = await client.rpc('stop_my_guess_game', { story_slug: storySlug });
  if (error !== null) throw new Error(`Could not stop showing the paragraphs: ${error.message}`);
}
