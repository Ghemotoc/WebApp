/**
 * Reads the library of writing prompts (S1-E11-129).
 *
 * Who calls it: hooks/usePromptLibrary.ts. What it calls next: four database functions that visitors
 * may ask too: prompt_library_page(), prompt_library_list(), library_prompt_page() and
 * random_library_prompt(). The database picks the random prompt and decides which stories this
 * reader may see. Nothing about the prompts somebody looks at is kept.
 */
import {
  toListedStory,
  type ListedStory,
  type ListedStoryRow,
} from '@/features/discovery/api/storyLists';
import {
  toPromptOnPage,
  type PromptOnPage,
  type PromptOnPageRow,
} from '@/features/hub/api/promptsPage';
import type { TopicCounts, WritingKind } from '@/lib/promptLibrary';
import type { AppSupabaseClient } from '@/lib/supabase';

/** One prompt as the cards show it. */
export interface LibraryPrompt {
  prompt_id: string;
  /** Its number, which stays when the name changes. */
  number: number;
  /** Its name and number in an address ("the-quiet-dragon-2"). */
  address: string;
  name: string;
  words: string;
  /** The language of the name and the words: English where it has no translation yet. */
  words_language: string;
  writing_kind: WritingKind;
  topic: string;
  /** How many stories from it this reader may see, by kind; essays and the like are "other". */
  written: Record<WritingKind | 'other', number>;
}

/** The page /prompts. */
export interface LibraryPage {
  /** The random prompt at the top. */
  card: LibraryPrompt;
  /** The prompt of this week with its stories, or null. */
  week: PromptOnPage | null;
  /** Five prompts of each kind; a kind without prompts is missing. */
  kinds: Partial<Record<WritingKind, LibraryPrompt[]>>;
  topics: TopicCounts;
}

/** The page of a kind or a topic. */
export interface LibraryList {
  /** Every prompt of a topic, or the first 24 of a kind. */
  prompts: LibraryPrompt[];
  total: number;
  topics: TopicCounts;
}

/** The page of one prompt. */
export interface OneLibraryPrompt {
  prompt: LibraryPrompt;
  /** False once it was taken out: nobody can start from it any more. */
  is_listed: boolean;
  /** At most 20, the newest first. */
  stories: ListedStory[];
  total: number;
}

/**
 * Reads /prompts.
 *
 * @param client - the shared Supabase client
 * @param language - the page's language
 * @returns the page, or null while the library has no prompt in the language
 * @throws when the database can't be reached
 */
export async function fetchLibraryPage(
  client: AppSupabaseClient,
  language: string,
): Promise<LibraryPage | null> {
  const { data, error } = await client.rpc('prompt_library_page', { wanted_language: language });
  if (error) throw new Error(error.message);
  const row = data as unknown as
    | (Omit<LibraryPage, 'week'> & { week: PromptOnPageRow | null })
    | null;
  if (row === null) return null;
  return { ...row, week: row.week === null ? null : toPromptOnPage(row.week) };
}

/**
 * Reads the page of a kind or a topic.
 *
 * @param client - the shared Supabase client
 * @param language - the page's language
 * @param place - the kind, and the topic or null
 * @returns the prompts, or null when the language has none there
 * @throws when the database can't be reached
 */
export async function fetchLibraryList(
  client: AppSupabaseClient,
  language: string,
  place: { kind: WritingKind; topic: string | null },
): Promise<LibraryList | null> {
  const { data, error } = await client.rpc('prompt_library_list', {
    wanted_language: language,
    wanted_kind: place.kind,
    // The generated types leave out that null means "every topic".
    wanted_topic: place.topic as string,
  });
  if (error) throw new Error(error.message);
  return data as unknown as LibraryList | null;
}

/**
 * Reads one prompt with the stories written from it.
 *
 * @param client - the shared Supabase client
 * @param language - the page's language
 * @param number - the prompt's number
 * @returns the prompt, or null when there is none
 * @throws when the database can't be reached
 */
export async function fetchOnePrompt(
  client: AppSupabaseClient,
  language: string,
  number: number,
): Promise<OneLibraryPrompt | null> {
  const { data, error } = await client.rpc('library_prompt_page', {
    wanted_language: language,
    prompt_number: number,
  });
  if (error) throw new Error(error.message);
  const row = data as unknown as
    | (Omit<OneLibraryPrompt, 'stories'> & { stories: ListedStoryRow[] })
    | null;
  return row === null ? null : { ...row, stories: row.stories.map(toListedStory) };
}

/** What a random prompt may be. */
export interface PromptWish {
  /** The kind of writing, or null for any. */
  kind: WritingKind | null;
  /** The topic, or null for any. */
  topic: string | null;
  /** The number of the prompt on screen, which doesn't come again at once. */
  butNot: number;
}

/**
 * Picks one prompt by chance.
 *
 * @param client - the shared Supabase client
 * @param language - the page's language
 * @param wish - what it may be
 * @returns the prompt, or null when nothing fits
 * @throws when the database can't be reached
 */
export async function fetchRandomPrompt(
  client: AppSupabaseClient,
  language: string,
  wish: PromptWish,
): Promise<LibraryPrompt | null> {
  const { data, error } = await client.rpc('random_library_prompt', {
    wanted_language: language,
    wanted_kind: wish.kind ?? undefined,
    wanted_topic: wish.topic ?? undefined,
    but_not: wish.butNot,
  });
  if (error) throw new Error(error.message);
  return data as unknown as LibraryPrompt | null;
}
