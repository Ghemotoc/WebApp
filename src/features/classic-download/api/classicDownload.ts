/**
 * Asks whether this reader may download a classic, and for the facts of its publisher's page
 * (story S1-E5-31).
 *
 * Who calls it: useClassicDownload.ts, and downloadClassic.ts once more when the file is ready. What
 * it calls: classic_download(slug) (supabase/migrations/…_s1_e5_31_classic_downloads.sql), which
 * holds every rule: the switch, the word-for-word check, the rights, the country and the age.
 */
import { z } from 'zod';

import type { AppSupabaseClient } from '@/lib/supabase';

/** The answer for a book that may be downloaded. The page text says which credit the file carries. */
const classicDownloadSchema = z.object({
  /** Changes with the book's text, so a file is never half old and half new. */
  version: z.string(),
  page_text: z.enum(['free_source', 'cc_by_sa', 'cc_by', 'unnamed']),
  source_title: z.string().nullable(),
  source_url: z.string().nullable(),
  licence_name: z.string().nullable(),
  licence_url: z.string().nullable(),
  author: z.object({ name: z.string(), is_collection: z.boolean() }),
  is_translation: z.boolean(),
  original_language: z.string().nullable(),
  translator_name: z.string().nullable(),
  /** The license of an open-license translation (S1-E5-40); missing until its migration is live. */
  translation_licence_name: z.string().nullish(),
  translation_licence_url: z.string().nullish(),
  first_published_year: z.number().nullable(),
});

/** What the database says about a book that may be downloaded. */
export type ClassicDownloadAnswer = z.infer<typeof classicDownloadSchema>;

/**
 * Reads the answer.
 *
 * @param client - the shared Supabase client
 * @param storySlug - the book's public address
 * @returns the facts, or null when this reader may not download the book
 * Errors: throws when the database can't be reached or answers in another shape.
 */
export async function fetchClassicDownload(
  client: AppSupabaseClient,
  storySlug: string,
): Promise<ClassicDownloadAnswer | null> {
  const { data, error } = await client.rpc('classic_download', { story_slug: storySlug });
  if (error !== null) throw new Error(`Could not ask about the download: ${error.message}`);
  return classicDownloadSchema.nullable().parse(data);
}
