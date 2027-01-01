/**
 * Writing prompts: the hub's prompt of the week and the campaign prompt beside it, tying a new
 * story to a prompt, and the staff lists (bundle GAPS-12c; board WritersHub, "Prompt of the week";
 * every language of the site and the campaign prompts: story S1-E11-104).
 *
 * Who calls it: hooks/useHubPrompts.ts (the hub, Home, Together and the new-story screen) and
 * hooks/useStaffPrompts.ts (the staff page at /staff/hub).
 * What it calls next (migrations gaps12c_writing_prompts and s1_e11_104_prompt_languages_and_campaigns):
 * - hub_writing_prompts(): the weekly prompts that have started, newest first, and the campaign
 *   prompt that runs today, in the reader's language, each with how many writers started a story
 *   from it. Members can't read the table itself.
 * - start_story_from_prompt(): the writer's own new story remembers its prompt.
 * - the writing_prompts table (read by staff with the contests area through its RLS policy),
 *   admin_save_writing_prompt() and admin_delete_writing_prompt(), which check the same area and
 *   write the audit log.
 */
import type { AppSupabaseClient } from '@/lib/supabase';

import { interfaceLanguages, type InterfaceLanguage } from '@/schemas/interfaceLanguages';

import { hubStaffErrorFrom } from './hubStaffErrors';

/**
 * The two kinds of prompt (S1-E11-104). weekly: 7 days from its start day, the prompt of the week.
 * campaign: from a first to a last day, about one classic, beside the weekly one.
 */
export type PromptKind = 'weekly' | 'campaign';

/** The kinds a story can be started from: also a prompt of the library (S1-E11-129). */
export type StartedPromptKind = PromptKind | 'library';

/** One prompt as members see it. */
export interface HubPrompt {
  promptId: string;
  kind: StartedPromptKind;
  /** The prompt in the reader's language, or in English when that language is missing. */
  words: string;
  /** The language the words are in, for screen readers (WCAG 3.1.2). */
  wordsLanguage: string;
  /** Its short name, the tag its stories carry (S1-E11-105); null when it has none. */
  tagName: string | null;
  /** The last of its days (YYYY-MM-DD, Romania time, included); empty for a prompt of the library. */
  endsOn: string;
  /** True while today is one of its days. */
  isCurrent: boolean;
  /** How many writers have a story started from it. */
  writerCount: number;
  /** The campaign's page, the part after /c/; null when there is none to open. */
  campaignSlug: string | null;
}

/** A prompt's words by language; a language without words is left out or empty. */
export type PromptWords = Partial<Record<InterfaceLanguage, string>>;

/** What staff fill in to add or change a prompt; id is null for a new one. */
export interface PromptDraft {
  id: string | null;
  kind: PromptKind;
  words: PromptWords;
  /** The short name in each language, the tag its stories carry (S1-E11-105). */
  tagNames: PromptWords;
  /** The first day (YYYY-MM-DD, Romania time). */
  startsOn: string;
  /** A campaign's last day; empty for a weekly prompt, which always runs 7 days. */
  endsOn: string;
  /** A campaign's page, the part after /c/; empty when it has none. */
  campaignSlug: string;
}

/** One prompt on the staff page, upcoming ones included. */
export interface StaffPrompt extends PromptDraft {
  id: string;
}

/** The longest a prompt may be; the database checks the same limit. */
export const promptLimit = 300;

/** The longest a prompt's short name may be; the database checks the same limit. */
export const promptTagLimit = 30;

/** A prompt ID as it travels in an address (?prompt=…): a UUID. */
const promptIdShape = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/**
 * Checks that a value from the address bar looks like a prompt ID before it goes anywhere.
 *
 * @param value - what ?prompt= holds, or null
 * @returns the ID, or null when it is missing or not a UUID
 */
export function promptIdFrom(value: string | null): string | null {
  if (value === null || !promptIdShape.test(value)) return null;
  return value;
}

/**
 * Reads a prompt's kind.
 *
 * @param kind - the kind as the database names it
 * @returns the kind; weekly for anything unknown
 */
function startedPromptKindOf(kind: string): StartedPromptKind {
  return kind === 'campaign' || kind === 'library' ? kind : 'weekly';
}

/**
 * The weekly prompts that have started, newest first (at most 8), then the campaign prompt that
 * runs today, if there is one.
 *
 * @param client - the shared Supabase client
 * @param language - the page's language, such as "sv"
 * @param linkedPromptId - a prompt a link asks for, included even when it is older; null for none
 * @returns the prompts; empty when staff haven't written one yet
 * @throws when the read fails
 */
export async function fetchHubPrompts(
  client: AppSupabaseClient,
  language: string,
  linkedPromptId: string | null,
): Promise<HubPrompt[]> {
  const { data, error } = await client.rpc('hub_writing_prompts', {
    wanted_language: language,
    wanted_prompt_id: linkedPromptId ?? undefined,
  });
  if (error !== null) throw new Error(`Could not read the writing prompts: ${error.message}`);
  return data.map((row) => ({
    promptId: row.prompt_id,
    kind: startedPromptKindOf(row.prompt_kind),
    words: row.words,
    wordsLanguage: row.words_language,
    // The generated types don't know that a prompt may have no short name: null then.
    tagName: (row.tag_name as string | null) ?? null,
    // The generated types don't know that a prompt of the library has no last day.
    endsOn: (row.ends_on as string | null) ?? '',
    isCurrent: row.is_current,
    writerCount: row.writer_count,
    // The generated types don't know that a prompt may have no page: the database sends null then.
    campaignSlug: (row.campaign_slug as string | null) ?? null,
  }));
}

/**
 * Ties the writer's own new story to the prompt it was started from.
 *
 * @param client - the shared Supabase client
 * @param storySlug - the story just made
 * @param promptId - the prompt picked on the hub
 * @returns true when the story now remembers the prompt; false when the database declined (the
 *   prompt left the hub, or the story already has one)
 * @throws when the call itself fails
 */
export async function startStoryFromPrompt(
  client: AppSupabaseClient,
  storySlug: string,
  promptId: string,
): Promise<boolean> {
  const { data, error } = await client.rpc('start_story_from_prompt', {
    story_slug: storySlug,
    prompt_id: promptId,
  });
  if (error !== null) throw new Error(`Could not tie the story to its prompt: ${error.message}`);
  return data;
}

/**
 * Puts a saved prompt's words together: English, Romanian and the other languages.
 *
 * @param row - the three places the table keeps them in
 * @returns the words by language, only the languages the site knows
 */
export function promptWordsFrom(row: {
  prompt_en: string;
  prompt_ro: string | null;
  other_words: unknown;
}): PromptWords {
  const words: PromptWords = { en: row.prompt_en };
  if (row.prompt_ro !== null) words.ro = row.prompt_ro;
  return { ...words, ...textsByLanguageFrom(row.other_words) };
}

/**
 * Reads a column that holds one text per language.
 *
 * @param texts - the column, such as {"sv": "Resväskan"}
 * @returns the texts, only the languages the site knows
 */
export function textsByLanguageFrom(texts: unknown): PromptWords {
  const saved = (texts ?? {}) as Record<string, unknown>;
  const known: PromptWords = {};
  for (const language of interfaceLanguages) {
    const text = saved[language];
    if (typeof text === 'string') known[language] = text;
  }
  return known;
}

/**
 * Every weekly and campaign prompt that isn't deleted, newest start day first, for staff. The
 * library's prompts come from content/prompts/, so the staff page leaves them out (S1-E11-129).
 *
 * @param client - the shared Supabase client
 * @returns the prompts; empty for anyone without the contests area (the policy shows them none)
 * @throws when the read fails
 */
export async function fetchStaffPrompts(client: AppSupabaseClient): Promise<StaffPrompt[]> {
  const { data, error } = await client
    .from('writing_prompts')
    .select(
      'id, prompt_kind, prompt_ro, prompt_en, other_words, tag_names, starts_on, ends_on, campaign_slug',
    )
    .neq('prompt_kind', 'library')
    .order('starts_on', { ascending: false });
  if (error !== null) throw new Error(`Could not read the writing prompts: ${error.message}`);
  return data.map((row) => ({
    id: row.id,
    kind: row.prompt_kind === 'campaign' ? 'campaign' : 'weekly',
    words: promptWordsFrom(row),
    tagNames: textsByLanguageFrom(row.tag_names),
    startsOn: row.starts_on,
    endsOn: row.ends_on ?? '',
    campaignSlug: row.campaign_slug ?? '',
  }));
}

/**
 * Adds a prompt, or changes one; logged with the before and after words.
 *
 * @param client - the shared Supabase client
 * @param draft - the words in each language and the days
 * @returns the prompt's ID
 * @throws HubStaffError
 */
export async function savePrompt(client: AppSupabaseClient, draft: PromptDraft): Promise<string> {
  // Step 1: English and Romanian have a place of their own; the others travel together.
  const { en = '', ro = '', ...otherWords } = draft.words;
  // Step 2: the database refuses what doesn't fit.
  const { data, error } = await client.rpc('admin_save_writing_prompt', {
    // The generated types want a string; null is how a new prompt is asked for.
    prompt_id: draft.id as string,
    prompt_ro: ro,
    prompt_en: en,
    starts_on: draft.startsOn,
    other_words: otherWords,
    prompt_kind: draft.kind,
    // Left out, the last day and the page are saved as none.
    ends_on: draft.endsOn === '' ? undefined : draft.endsOn,
    campaign_slug: draft.campaignSlug,
    tag_names: draft.tagNames,
  });
  if (error !== null) throw hubStaffErrorFrom(error);
  return data;
}

/**
 * Takes a prompt off the hub and the staff list; the audit log keeps its words.
 *
 * @param client - the shared Supabase client
 * @param promptId - the prompt to delete
 * @throws HubStaffError
 */
export async function deletePrompt(client: AppSupabaseClient, promptId: string): Promise<void> {
  const { error } = await client.rpc('admin_delete_writing_prompt', { prompt_id: promptId });
  if (error !== null) throw hubStaffErrorFrom(error);
}
