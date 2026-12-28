/**
 * Asks whether this reader may download a classic, and for the facts of its publisher's page
 * (story S1-E5-31).
 *
 * Who calls it: useClassicDownload.ts, and downloadClassic.ts once more when the file is ready. What
 * it calls: classic_download(slug) (supabase/migrations/…_s1_e5_31_classic_downloads.sql), which
 * holds every rule: the switch, the word-for-word check, the rights, the country and the age.
 */
import type { AppSupabaseClient } from '@/lib/supabase';
import { classicDownloadAnswerSchema, type ClassicDownloadAnswer } from '@/schemas/classicDownload';

export type { ClassicDownloadAnswer };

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
  return classicDownloadAnswerSchema.nullable().parse(data);
}
