/**
 * The staff calls for the six groups of Help and the three pages in its note (S1-E20-04).
 *
 * Who calls it: hooks/useHelpPlaces.ts, on Website › Help. What it calls next: the database's
 * admin_help_places(), admin_set_help_group() and admin_set_help_note(), which check that the
 * person may edit the website and log each change.
 */
import { z } from 'zod';

import type { AppSupabaseClient } from '@/lib/supabase';
import { helpGroupKeys, type HelpGroupKey } from '@/schemas/websiteContent';

import { websiteErrorFrom } from '../websiteContentStore';

/** What admin_help_places() answers. */
const helpPlacesSchema = z.object({
  /** The six groups in order, each with its name by language code. */
  groups: z.array(
    z.object({ key: z.enum(helpGroupKeys), names: z.record(z.string(), z.string()) }),
  ),
  /** Each page's group, by the page's address. */
  pages: z.record(z.string(), z.enum(helpGroupKeys)),
  /** The addresses of the pages in the note, in order; empty when there is no note. */
  note: z.array(z.string()),
});
export type HelpPlaces = z.infer<typeof helpPlacesSchema>;

/**
 * Reads the groups, each page's group and the note.
 *
 * @param client - the shared Supabase client
 * @returns the places; throws a WebsiteContentError when the database refuses
 */
export async function fetchHelpPlaces(client: AppSupabaseClient): Promise<HelpPlaces> {
  const { data, error } = await client.rpc('admin_help_places');
  if (error !== null) throw websiteErrorFrom(error);
  return helpPlacesSchema.parse(data);
}

/**
 * Puts a help page in a group, for every language.
 *
 * @param client - the shared Supabase client
 * @param pageKey - the page's address, such as "getting-started"
 * @param group - one of the six
 * @returns nothing; throws a WebsiteContentError when the database refuses
 */
export async function saveHelpGroup(
  client: AppSupabaseClient,
  pageKey: string,
  group: HelpGroupKey,
): Promise<void> {
  const { error } = await client.rpc('admin_set_help_group', {
    page_key: pageKey,
    new_group: group,
  });
  if (error !== null) throw websiteErrorFrom(error);
}

/**
 * Chooses the pages in the note.
 *
 * @param client - the shared Supabase client
 * @param pageKeys - three different live pages in order, or none to hide the note
 * @returns nothing; throws a WebsiteContentError when the database refuses
 */
export async function saveHelpNote(client: AppSupabaseClient, pageKeys: string[]): Promise<void> {
  const { error } = await client.rpc('admin_set_help_note', { page_keys: pageKeys });
  if (error !== null) throw websiteErrorFrom(error);
}
