/**
 * promptsPage: every writing prompt that has started, each with the stories written from it, for
 * the page /prompts (S1-E11-107; Robert, 24 Dec 2026, 13:12 UTC: "a specific area where people can
 * see all the stories that were part of this prompt thing").
 *
 * Who calls it: hooks/usePromptsPage.ts, and the library of prompts for the prompt of this week
 * (src/features/prompts). What it calls next: prompts_page(), which visitors may ask
 * too. It leaves out prompts that haven't started and every story this reader may not see (drafts,
 * deleted, moderated, above their rating, across a block, hidden in their country).
 */
import {
  toListedStory,
  type ListedStory,
  type ListedStoryRow,
} from '@/features/discovery/api/storyLists';
import type { AppSupabaseClient } from '@/lib/supabase';

import type { PromptKind } from './hubPrompts';

/** One prompt as the database sends it. */
export interface PromptOnPageRow {
  prompt_id: string;
  prompt_kind: PromptKind;
  words: string;
  words_language: string;
  tag_name: string | null;
  starts_on: string;
  ends_on: string;
  is_current: boolean;
  campaign_slug: string | null;
  total: number;
  stories: ListedStoryRow[];
}

/** One prompt with its stories. */
export interface PromptOnPage {
  promptId: string;
  kind: PromptKind;
  /** The prompt in the page's language, or in English when that language is missing. */
  words: string;
  /** The language the words are in, for screen readers (WCAG 3.1.2). */
  wordsLanguage: string;
  /** Its short name, the tag its stories carry; null when it has none. */
  tagName: string | null;
  /** Its first and last day (YYYY-MM-DD, Romania time, both included). */
  startsOn: string;
  endsOn: string;
  /** True while today is one of its days. */
  isCurrent: boolean;
  /** The campaign's page, the part after /c/; null when there is none to open. */
  campaignSlug: string | null;
  /** How many stories this reader may see, also beyond the cards that came. */
  total: number;
  /** Up to 20 cards, newest first (CLAUDE.md rule 20). */
  stories: ListedStory[];
}

/**
 * Turns a row into what the screens use.
 *
 * @param row - one prompt as the database sends it
 * @returns the prompt with its stories
 */
export function toPromptOnPage(row: PromptOnPageRow): PromptOnPage {
  return {
    promptId: row.prompt_id,
    kind: row.prompt_kind,
    words: row.words,
    wordsLanguage: row.words_language,
    tagName: row.tag_name,
    startsOn: row.starts_on,
    endsOn: row.ends_on,
    isCurrent: row.is_current,
    campaignSlug: row.campaign_slug,
    total: row.total,
    stories: row.stories.map(toListedStory),
  };
}

/**
 * Reads the page.
 *
 * @param client - the shared Supabase client
 * @param language - the page's language, such as "sv"
 * @returns this week's prompt, the campaign that runs today, then the earlier ones, newest first;
 *   empty before the first prompt
 * @throws when the read fails
 */
export async function fetchPromptsPage(
  client: AppSupabaseClient,
  language: string,
): Promise<PromptOnPage[]> {
  const { data, error } = await client.rpc('prompts_page', { wanted_language: language });
  if (error !== null) throw new Error(`Could not read the prompts page: ${error.message}`);
  return (data as unknown as PromptOnPageRow[]).map(toPromptOnPage);
}
