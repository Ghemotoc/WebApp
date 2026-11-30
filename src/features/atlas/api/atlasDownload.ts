/**
 * Download the Atlas: what the PDF holds, read from the database (story PREMIUM-3; Robert, 30 Nov
 * 2026; board E43).
 *
 * Who calls it: ../lib/makeAtlasPdf.ts. What it calls: atlas_download() in
 * supabase/migrations/…_premium3_atlas_download.sql, which checks the story is the writer's and
 * the premium check (atlas_pdf); a refusal comes back as an AtlasChangeError with the hint
 * 'premium', which the dialog turns into the Premium note (board E44).
 */
import type { Json } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';

import type { AtlasPdfBook } from '../lib/atlasPdfPlan';

import { checkedAnswer } from './checkedAnswer';

/** One book as the database hands it over, with its characters' picture states. */
export interface AtlasDownloadBook extends AtlasPdfBook {
  /** Each character's picture state by the character's ID, for pictureViewsFromJson(). */
  pictures: Json;
}

/** What the PDF holds: the series (when the writer asked for it) and the books in order. */
export interface AtlasDownload {
  series: { name: string; slug: string } | null;
  books: AtlasDownloadBook[];
}

/** One book's row as atlas_download() writes it. */
interface BookRow {
  id: string;
  slug: string;
  title: string;
  language_code: string;
  tables: AtlasPdfBook['tables'];
  pictures: Json;
}

/**
 * Reads the Atlas rows of one story, or of every book in its series.
 *
 * @param client - the signed-in Supabase client
 * @param storySlug - the story whose Atlas is open
 * @param wholeSeries - true for "Whole series"
 * @returns the download, or null when the story isn't the writer's
 * @throws AtlasChangeError with the hint 'premium' when the writer can't use the download, or
 *   another error when the database can't be reached
 */
export async function fetchAtlasDownload(
  client: AppSupabaseClient,
  storySlug: string,
  wholeSeries: boolean,
): Promise<AtlasDownload | null> {
  const answer = await client.rpc('atlas_download', {
    story_slug: storySlug,
    whole_series: wholeSeries,
  });
  const data = checkedAnswer(answer, 'download the Atlas', ['ok', 'not_found']);
  if (data.outcome === 'not_found') return null;
  const raw = data as unknown as { series: AtlasDownload['series']; books: BookRow[] };
  return {
    series: raw.series,
    books: raw.books.map((book) => ({
      id: book.id,
      slug: book.slug,
      title: book.title,
      languageCode: book.language_code,
      tables: book.tables,
      pictures: book.pictures,
    })),
  };
}
