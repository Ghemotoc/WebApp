/**
 * Makes the Atlas PDF on the writer's device and saves it (story PREMIUM-3; Robert, 30 Nov 2026;
 * board E43: "A PDF named … made on this device. <the product> keeps no copy.").
 *
 * Who calls it: ../hooks/useAtlasDownload.ts. What it calls: api/atlasDownload.ts for the rows,
 * pictureViewsFromJson() and pictureForWord() for the characters' checked pictures,
 * atlasPdfPlan() for what goes in, and planToPdf() (pdfmake, loaded only when needed) for the
 * file. Nothing is uploaded or stored.
 */
import { pictureForWord } from '@/features/data-export/lib/pictureForWord';
import type { PlanWords } from '@/features/data-export/lib/planForWord';
import { pictureViewsFromJson } from '@/features/pictures/api/pictures';
import { planToPdf } from '@/lib/pdf/planToPdf';
import type { AppSupabaseClient } from '@/lib/supabase';
import type { WordLabels, WordPicture } from '@/lib/word/wordTypes';

import { fetchAtlasDownload, type AtlasDownloadBook } from '../api/atlasDownload';

import { atlasPdfFileName, atlasPdfPlan, type AtlasPdfChoice } from './atlasPdfPlan';

/** The words the file needs, already translated. */
export interface AtlasPdfWords {
  plan: PlanWords;
  labels: WordLabels;
  /** "Atlas", for the file's name. */
  atlasWord: string;
  /** Today, written out, for the file's name ("30 Nov 2026"). */
  today: string;
  writerName: string;
  emptyNote: string;
}

/** What the writer asked for: the dialog's choice and whether it is the whole series. */
export interface AtlasPdfRequest extends AtlasPdfChoice {
  wholeSeries: boolean;
}

/**
 * Loads the pictures that passed the picture check, by character ID. A picture that can't be
 * loaded is left out, and the character shows its initials instead.
 */
async function checkedPictures(
  client: AppSupabaseClient,
  books: AtlasDownloadBook[],
): Promise<Map<string, WordPicture>> {
  const loaded = new Map<string, WordPicture>();
  for (const book of books) {
    // Step 1: a signed address for each picture the writer may see that passed the check.
    const views = await pictureViewsFromJson(client, book.pictures);
    for (const [characterId, view] of Object.entries(views)) {
      if (view.state !== 'visible' || view.url === null) continue;
      // Step 2: the file, drawn as PNG or JPEG for pdfmake.
      const response = await fetch(view.url);
      if (!response.ok) continue;
      const ready = await pictureForWord(await response.blob());
      if (ready !== null) loaded.set(characterId, ready);
    }
  }
  return loaded;
}

/** Hands the finished file to the browser as a download. */
function saveOnDevice(bytes: Uint8Array, fileName: string): void {
  const url = URL.createObjectURL(new Blob([Uint8Array.from(bytes)], { type: 'application/pdf' }));
  const link = document.createElement('a');
  link.href = url;
  link.download = fileName;
  // The link joins the page for its click: a browser may name a file from a link outside the page
  // just "download".
  document.body.append(link);
  link.click();
  link.remove();
  // Freed later, once the browser has surely started saving: a file freed too early loses its
  // name too.
  window.setTimeout(() => URL.revokeObjectURL(url), 30_000);
}

/**
 * Makes the Atlas PDF and saves it on the device.
 *
 * @param client - the signed-in Supabase client
 * @param storySlug - the story whose Atlas is open
 * @param request - the parts, pictures, private notes and this book or the whole series
 * @param words - the translated words
 * @returns the file's name, or null when the story isn't the writer's
 * @throws AtlasChangeError with the hint 'premium' when the writer can't use the download, or an
 *   error when the database, a picture or pdfmake fails (the dialog shows a plain message)
 */
export async function makeAtlasPdf(
  client: AppSupabaseClient,
  storySlug: string,
  request: AtlasPdfRequest,
  words: AtlasPdfWords,
): Promise<string | null> {
  // Step 1: the rows of this book or every book of the series.
  const download = await fetchAtlasDownload(client, storySlug, request.wholeSeries);
  if (download === null || download.books.length === 0) return null;
  // Step 2: the characters' checked pictures, when the writer kept Pictures on.
  const pictures = request.withPictures
    ? await checkedPictures(client, download.books)
    : new Map<string, WordPicture>();
  // Step 3: the plan, then the file, named after the series or the book.
  const title = download.series?.name ?? download.books[0]?.title ?? '';
  const plan = atlasPdfPlan(download.books, words.plan, request, {
    title,
    writerName: words.writerName,
    emptyNote: words.emptyNote,
  });
  const bytes = await planToPdf(plan, { labels: words.labels, pictures });
  const fileName = atlasPdfFileName(title, words.atlasWord, words.today);
  saveOnDevice(bytes, fileName);
  return fileName;
}
