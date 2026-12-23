/**
 * The sketch a member typed in the home page's small editor before joining, kept with the account
 * at sign-up (KEEPIT-1; Robert, 12 Dec 2026: "they should have it as a draft in their account";
 * card 06:05 UTC: kept, finished as chapter 1).
 *
 * The database keeps one sketch per member in kept_sketches (policy kept_sketches_select_own),
 * written only by the sign-up (keep_sign_up_sketch()). Write shows it as a draft card; making a
 * story from that card turns it into chapter 1 (start_chapter_from_kept_sketch()); Delete drops it.
 * Who calls it: hooks/useKeptSketch.ts and hooks/useNewStoryForm.ts.
 * What it calls next: the database functions my_kept_sketch(), start_chapter_from_kept_sketch()
 * and discard_kept_sketch() (supabase/migrations/…_keepit_1_home_sketch_kept_at_sign_up.sql).
 */
import type { AppSupabaseClient } from '@/lib/supabase';

import type { CreateChapterResult } from './chapters';

/** The address of the New story form that turns the sketch into chapter 1. */
export const newStoryFromSketchPath = '/write/new?from=sketch';

/** What the Write card shows about the kept sketch. */
export interface KeptSketchSummary {
  /** The chapter title typed on the home page, or an empty string. */
  title: string;
  /** The first paragraph as plain words (at most 200 characters), or an empty string. */
  opening: string;
  /** How many words the text holds. */
  words: number;
  /** The layout picked on the home page. */
  layout: 'prose' | 'poem' | 'play';
  /** When the sign-up kept it, as an ISO time. */
  keptAt: string;
}

/**
 * Checks the database's answer has the shape the card needs.
 *
 * @param answer - my_kept_sketch()'s answer
 * @returns the summary, or null when there is no sketch
 * Errors: throws when the answer has an unexpected shape.
 */
function toSummary(answer: unknown): KeptSketchSummary | null {
  if (answer === null) return null;
  const fields = answer as Partial<Record<keyof KeptSketchSummary, unknown>>;
  const isKnownLayout =
    fields.layout === 'prose' || fields.layout === 'poem' || fields.layout === 'play';
  if (
    typeof fields.title !== 'string' ||
    typeof fields.opening !== 'string' ||
    typeof fields.words !== 'number' ||
    typeof fields.keptAt !== 'string' ||
    !isKnownLayout
  ) {
    throw new Error(`Unexpected answer from my_kept_sketch: ${JSON.stringify(answer)}`);
  }
  return {
    title: fields.title,
    opening: fields.opening,
    words: fields.words,
    layout: fields.layout as KeptSketchSummary['layout'],
    keptAt: fields.keptAt,
  };
}

/**
 * Reads the signed-in member's kept sketch.
 *
 * @param client - the shared Supabase client
 * @returns the summary, or null when there is none
 * Errors: throws with Supabase's message when the database can't be reached.
 */
export async function fetchKeptSketch(
  client: AppSupabaseClient,
): Promise<KeptSketchSummary | null> {
  const { data, error } = await client.rpc('my_kept_sketch');
  if (error !== null) throw new Error(`Could not read the kept sketch: ${error.message}`);
  return toSummary(data ?? null);
}

/** What turning the sketch into a chapter can answer: create_chapter()'s outcomes, or no sketch. */
export type StartFromSketchResult =
  CreateChapterResult | { outcome: 'no_sketch' | 'is_translation' };

/**
 * Turns the kept sketch into the first draft chapter of a story the member has just made.
 *
 * @param client - the shared Supabase client
 * @param storySlug - the new story's address
 * @returns ok with the chapter's code and position, no_sketch, not_active, not_found or
 *   is_translation
 * Errors: throws when the database can't be reached or answers in an unexpected shape.
 */
export async function startChapterFromKeptSketch(
  client: AppSupabaseClient,
  storySlug: string,
): Promise<StartFromSketchResult> {
  const { data, error } = await client.rpc('start_chapter_from_kept_sketch', {
    story_slug: storySlug,
  });
  if (error !== null) throw new Error(`Could not start the chapter: ${error.message}`);
  const answer = data as { outcome?: string; code?: string; position?: number } | null;
  if (
    answer?.outcome === 'ok' &&
    typeof answer.code === 'string' &&
    typeof answer.position === 'number'
  ) {
    return { outcome: 'ok', code: answer.code, position: answer.position };
  }
  const otherOutcomes = ['no_sketch', 'not_active', 'not_found', 'is_translation'] as const;
  const outcome = otherOutcomes.find((known) => known === answer?.outcome);
  if (outcome !== undefined) return { outcome } as StartFromSketchResult;
  throw new Error(
    `Unexpected answer from start_chapter_from_kept_sketch: ${JSON.stringify(answer)}`,
  );
}

/**
 * Deletes the kept sketch ("Delete" on the Write card).
 *
 * @param client - the shared Supabase client
 * Errors: throws with Supabase's message when the database can't be reached.
 */
export async function discardKeptSketch(client: AppSupabaseClient): Promise<void> {
  const { error } = await client.rpc('discard_kept_sketch');
  if (error !== null) throw new Error(`Could not delete the kept sketch: ${error.message}`);
}
