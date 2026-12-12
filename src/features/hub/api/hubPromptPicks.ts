/**
 * hubPromptPicks: Prompt picks, the three stories staff pick from a prompt of the week (board
 * A03 of the website new look; NEWLOOK-3c; Robert, 5 Dec 2026, 17:05 UTC: an evergreen,
 * staff-run community feature in place of the board's "Last Sunday's shelf").
 * Who calls it: useHubPromptPicks (the hub section) and useStaffPromptPicks (Staff › Hub).
 * What it calls next: hub_prompt_picks(), admin_prompt_picks_state(), admin_set_prompt_picks()
 * and admin_set_prompt_picks_shown() in …_newlook_prompt_picks.sql.
 */
import { z } from 'zod';

import type { AppSupabaseClient } from '@/lib/supabase';

import { hubStaffErrorFrom } from './hubStaffErrors';

/** One story as both the hub and the staff list get it. */
const pickedStorySchema = z.object({
  story_id: z.string(),
  slug: z.string(),
  title: z.string(),
  writer_handle: z.string(),
  likes: z.number().int().nonnegative(),
  reads: z.number().int().nonnegative(),
});

/** What hub_prompt_picks() answers when there is something to show. */
const hubPicksSchema = z.object({
  prompt_id: z.string(),
  prompt_ro: z.string(),
  prompt_en: z.string(),
  stories: z.array(pickedStorySchema).min(1),
});

/** What admin_prompt_picks_state() answers. */
const staffStateSchema = z.object({
  is_shown: z.boolean(),
  picks: z.array(z.string()),
  suggestions: z.array(pickedStorySchema),
});

/** One picked or suggested story. */
export interface PickedStory {
  storyId: string;
  slug: string;
  title: string;
  writerHandle: string;
  likes: number;
  reads: number;
}

/** The picks a member sees, with the prompt they came from. */
export interface HubPromptPicks {
  promptId: string;
  promptRo: string;
  promptEn: string;
  stories: PickedStory[];
}

/** What Staff › Hub shows for one prompt. */
export interface StaffPromptPicks {
  /** Whether the hub shows the section (the prompt_picks flag). */
  isShown: boolean;
  /** The current picks' story IDs, in order. */
  picks: string[];
  /** Up to 20 stories from the prompt, the most liked first. */
  suggestions: PickedStory[];
}

/**
 * Turns one story row from the database into the app's shape.
 *
 * @param row - a checked row
 * @returns the story
 */
function toPickedStory(row: z.infer<typeof pickedStorySchema>): PickedStory {
  return {
    storyId: row.story_id,
    slug: row.slug,
    title: row.title,
    writerHandle: row.writer_handle,
    likes: row.likes,
    reads: row.reads,
  };
}

/**
 * Reads the picks the signed-in member may see.
 *
 * @param client - the Supabase client
 * @returns the picks, or null when the section stays hidden (switched off or nothing picked)
 * @throws Error when the read fails
 */
export async function fetchHubPromptPicks(
  client: AppSupabaseClient,
): Promise<HubPromptPicks | null> {
  // Step 1: the database applies every reader rule (rating, blocks, country).
  const { data, error } = await client.rpc('hub_prompt_picks');
  if (error !== null) throw new Error(`Could not read the prompt picks: ${error.message}`);
  // Step 2: null hides the section; anything else must have the expected shape.
  if (data === null) return null;
  const picks = hubPicksSchema.parse(data);
  return {
    promptId: picks.prompt_id,
    promptRo: picks.prompt_ro,
    promptEn: picks.prompt_en,
    stories: picks.stories.map(toPickedStory),
  };
}

/**
 * Reads the switch, the picks and the suggestions for one prompt (Staff › Hub).
 *
 * @param client - the Supabase client
 * @param promptId - the prompt
 * @returns the staff view
 * @throws HubStaffError when the database refuses (for example, not contest staff)
 */
export async function fetchStaffPromptPicks(
  client: AppSupabaseClient,
  promptId: string,
): Promise<StaffPromptPicks> {
  const { data, error } = await client.rpc('admin_prompt_picks_state', { prompt_id: promptId });
  if (error !== null) throw hubStaffErrorFrom(error);
  const state = staffStateSchema.parse(data);
  return {
    isShown: state.is_shown,
    picks: state.picks,
    suggestions: state.suggestions.map(toPickedStory),
  };
}

/** A change to one prompt's picks. */
export interface PromptPicksChange {
  promptId: string;
  /** The stories in their places; an empty list takes the picks down. */
  storyIds: string[];
  /** Why, for the audit log. */
  reason: string;
}

/**
 * Replaces one prompt's picks.
 *
 * @param client - the Supabase client
 * @param change - the prompt, the stories and the reason
 * @throws HubStaffError when the database refuses (too many, not from the prompt, no reason)
 */
export async function savePromptPicks(
  client: AppSupabaseClient,
  change: PromptPicksChange,
): Promise<void> {
  const { error } = await client.rpc('admin_set_prompt_picks', {
    prompt_id: change.promptId,
    story_ids: change.storyIds,
    reason: change.reason,
  });
  if (error !== null) throw hubStaffErrorFrom(error);
}

/**
 * Switches the hub's Prompt picks section on or off.
 *
 * @param client - the Supabase client
 * @param turnOn - true to show it
 * @throws HubStaffError when the database refuses
 */
export async function setPromptPicksShown(
  client: AppSupabaseClient,
  turnOn: boolean,
): Promise<void> {
  const { error } = await client.rpc('admin_set_prompt_picks_shown', { turn_on: turnOn });
  if (error !== null) throw hubStaffErrorFrom(error);
}
