/**
 * storyPrompt: the writing prompt of the writer's own story, for its settings (S1-E11-105).
 *
 * Who calls it: hooks/useStoryPrompt.ts. What it calls next: my_story_prompt() and
 * leave_story_prompt(), which answer only for the writer's own story.
 */
import { storyPromptFrom, type StoryPrompt } from '@/lib/promptTagName';
import type { AppSupabaseClient } from '@/lib/supabase';

/**
 * Reads the prompt a story was started from.
 *
 * @param client - the shared Supabase client
 * @param storySlug - the writer's story
 * @returns the prompt, or null when the story has none
 * @throws when the read fails
 */
export async function fetchStoryPrompt(
  client: AppSupabaseClient,
  storySlug: string,
): Promise<StoryPrompt | null> {
  const { data, error } = await client.rpc('my_story_prompt', { story_slug: storySlug });
  if (error !== null) throw new Error(`Could not read the story's prompt: ${error.message}`);
  return storyPromptFrom(data as unknown as Parameters<typeof storyPromptFrom>[0]);
}

/**
 * Takes the prompt's tag off a story.
 *
 * @param client - the shared Supabase client
 * @param storySlug - the writer's story
 * @throws when the call fails
 */
export async function leaveStoryPrompt(
  client: AppSupabaseClient,
  storySlug: string,
): Promise<void> {
  // false means the tag was already off (another tab), which is what the writer asked for.
  const { error } = await client.rpc('leave_story_prompt', { story_slug: storySlug });
  if (error !== null) throw new Error(`Could not take the prompt's tag off: ${error.message}`);
}
