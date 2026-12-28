/**
 * What classic_download() answers about a book that may be downloaded (stories S1-E5-31 and
 * S1-E16-32), one shape for the website and the apps.
 *
 * Who calls it: src/features/classic-download/api/classicDownload.ts, and the apps through the
 * Kotlin class that `npm run apps:api` writes from it (contracts/app-api-allowlist.json).
 */
import { z } from 'zod';

/** The answer for a book that may be downloaded. The page text says which credit the file carries. */
export const classicDownloadAnswerSchema = z.object({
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
  first_published_year: z.int().nullable(),
});

/** What the database says about a book that may be downloaded. */
export type ClassicDownloadAnswer = z.infer<typeof classicDownloadAnswerSchema>;
