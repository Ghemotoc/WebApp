/**
 * joinPrompt: what the join prompt for visitors shows when it opens (board A19; Robert, 10 Dec
 * 2026, 10:14 UTC): the staff's promotion line live now in the visitor's language, and five story
 * covers at random.
 *
 * Who calls it: components/JoinPromptDialog.tsx, as the dialog opens.
 * What it calls next: join_prompt_now() in …_newlook_a19_join_prompt.sql, which picks the covers
 * from classics and staff picks saved as all_ages by writers aged 18 or over, never a story hidden
 * in the visitor's country. The answer holds nothing private: a visitor reads it signed out.
 */
import { z } from 'zod';

import {
  toListedStory,
  type ListedStory,
  type ListedStoryRow,
} from '@/features/discovery/api/storyLists';
import type { AppSupabaseClient } from '@/lib/supabase';

/** What the dialog shows. */
export interface JoinPromptContent {
  /** The staff's promotion line, or null when none is live in this language or in English. */
  promotion: string | null;
  /** Up to five stories, each a link to its story page. */
  covers: ListedStory[];
}

/** The outer shape of join_prompt_now()'s answer; the covers are story cards (story_card_json). */
const joinPromptSchema = z.object({
  promotion: z.string().nullable(),
  covers: z.array(z.unknown()),
});

/**
 * Reads the line and covers for one interface language.
 *
 * @param client - the shared Supabase client
 * @param languageCode - the interface language ("en", "ro")
 * @returns the promotion line and up to five covers
 * @throws when the database can't be reached or answers something unexpected
 */
export async function fetchJoinPrompt(
  client: AppSupabaseClient,
  languageCode: string,
): Promise<JoinPromptContent> {
  // Step 1: ask the database; it applies every rule for the covers.
  const { data, error } = await client.rpc('join_prompt_now', { wanted_language: languageCode });
  if (error !== null) throw new Error(error.message);
  // Step 2: check the outer shape, then read each cover as every story list does.
  const answer = joinPromptSchema.parse(data);
  const covers = (answer.covers as ListedStoryRow[]).map(toListedStory);
  return { promotion: answer.promotion, covers: covers.slice(0, 5) };
}
