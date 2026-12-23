/**
 * Moods: the twelve moods a writer can tick on a story, at most two (MOODS-1; Robert, 17 Dec
 * 2026, proposal 3 of the genres and tags doc: people search by feeling, "sad poems").
 *
 * Who calls it: hooks/useMoods.ts (story settings and the new story wizard),
 * api/stories.ts (the save, after the other settings) and Discover's mood filter
 * (src/features/discovery/hooks/useStoryListMoods.ts, MOODS-2).
 * What it calls next: Supabase: the moods table (moods_select_public, anyone may read) and
 * set_my_story_moods() and story_list_moods() (supabase/migrations/20270205101220_moods1_story_moods.sql).
 * The list lives in the database, not the locale files, like genres, so it never travels with
 * the app's first pages.
 */
import { nameInLanguage, namesFrom, type NamesByLanguage } from '@/lib/namesByLanguage';
import type { AppSupabaseClient } from '@/lib/supabase';

import type { SettingsOutcome } from './stories';

/** One mood as the screens use it. */
export interface Mood {
  /** The key saved on the story ("feel_good"). */
  slug: string;
  /** Its name in each interface language (S1-E18-16). */
  names: NamesByLanguage;
}

/**
 * A mood's name in the interface language, English where that language has none (S1-E18-16).
 *
 * @param mood - the mood
 * @param language - the interface language ("ro", "en", "sv"...)
 * @returns the name to show
 */
export function moodName(mood: Pick<Mood, 'names'>, language: string): string {
  return nameInLanguage(mood.names, language);
}

/**
 * Reads the twelve moods in the list's order.
 *
 * @param client - the shared Supabase client
 * @returns the moods
 * Errors: throws with Supabase's message when the database can't be reached.
 */
export async function fetchMoods(client: AppSupabaseClient): Promise<Mood[]> {
  // Every column, so a page that is newer than the database for a minute still gets its moods.
  const { data, error } = await client.from('moods').select('*').order('position');
  if (error !== null) throw new Error(`Could not read the moods: ${error.message}`);
  return data.map((row) => ({
    slug: row.slug,
    names: { ...namesFrom(row.names), en: row.name_en, ro: row.name_ro },
  }));
}

/**
 * Reads the moods Discover's filter offers: only those on stories this reader may see (MOODS-2;
 * story_list_moods() applies every reader rule), so no choice leads to an empty page.
 *
 * @param client - the shared Supabase client
 * @returns the moods in use, in the list's order
 * Errors: throws with Supabase's message when the database can't be reached.
 */
export async function fetchStoryListMoods(client: AppSupabaseClient): Promise<Mood[]> {
  const { data, error } = await client.rpc('story_list_moods');
  if (error !== null) throw new Error(`Could not read the moods in use: ${error.message}`);
  return data.map((row) => ({
    slug: row.slug,
    names: { ...namesFrom(row.names), en: row.name_en, ro: row.name_ro },
  }));
}

/**
 * Saves the writer's own story's moods; the database writes them to every edition of the story.
 *
 * @param client - the shared Supabase client
 * @param slug - the story's public address
 * @param moodSlugs - mood slugs, at most two; an empty list clears them
 * @returns 'ok', 'not_active' or 'not_found'
 * Errors: throws when the database refuses a mood (an unknown one or a third) or can't be reached.
 */
export async function setMyStoryMoods(
  client: AppSupabaseClient,
  slug: string,
  moodSlugs: string[],
): Promise<SettingsOutcome> {
  const { data, error } = await client.rpc('set_my_story_moods', {
    story_slug: slug,
    wanted_moods: moodSlugs,
  });
  if (error !== null) throw new Error(`Could not save the story's moods: ${error.message}`);
  // Step 2: the database answers with one outcome word, like every settings save.
  const outcome = (data as { outcome?: string } | null)?.outcome;
  if (outcome === 'not_active' || outcome === 'not_found') return outcome;
  return 'ok';
}
