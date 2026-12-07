/**
 * The choices of "Download" on the Chapters page and what they take from a story (bundle
 * NEWLOOK-7a, board D19): what goes in the file, its format, and the "4 chapters · 1 footnote"
 * the dialog shows under them.
 * It is kept apart from storyDownload.ts, which loads the Word and PDF builders, so the Chapters
 * page can show the counts without loading them.
 * Who calls it: useStoryDownload and storyDownload.ts. What it calls: footnotesIn(). It is pure,
 * so it is tested alone.
 */
import { footnotesIn } from '@/lib/chapter-footnotes';

import type { DataExportDocument, ExportedChapter } from '../api/dataExport';

/** What goes in the file (board D19, "What"). */
export type StoryDownloadWhat = 'whole' | 'published' | 'chapter';

/** The file's format (board D19, "Format"). */
export type StoryDownloadFormat = 'word' | 'pdf' | 'markdown';

/** The writer's choices in the dialog. */
export interface StoryDownloadChoice {
  storyId: string;
  what: StoryDownloadWhat;
  /** For "One chapter": the chapter's place in the story; ignored otherwise. */
  chapterPosition: number | null;
  format: StoryDownloadFormat;
}

/** A finished file, ready to hand to the browser. */
export interface StoryDownloadFile {
  fileName: string;
  blob: Blob;
}

/**
 * The story's live chapters the choice takes, first to last.
 *
 * @param document - the writer's data file
 * @param choice - what the writer picked
 * @returns the chapter rows; empty when nothing matches (no published chapter yet, say)
 */
export function chaptersForDownload(
  document: DataExportDocument,
  choice: Pick<StoryDownloadChoice, 'storyId' | 'what' | 'chapterPosition'>,
): ExportedChapter[] {
  const live = (document.tables.chapters ?? [])
    .filter((chapter) => chapter.story_id === choice.storyId && chapter.deleted_at === null)
    .sort((first, second) => first.position - second.position);
  if (choice.what === 'published') return live.filter((chapter) => chapter.status === 'published');
  if (choice.what === 'chapter') {
    return live.filter((chapter) => chapter.position === choice.chapterPosition);
  }
  return live;
}

/** The numbers the dialog shows under the choices: "4 chapters · 1 footnote". */
export interface StoryDownloadCounts {
  chapters: number;
  footnotes: number;
}

/**
 * How many chapters and notes the file will hold, read from the same rows the file is made from.
 *
 * @returns the two counts
 */
export function storyDownloadCounts(
  document: DataExportDocument,
  choice: Pick<StoryDownloadChoice, 'storyId' | 'what' | 'chapterPosition'>,
): StoryDownloadCounts {
  const chapters = chaptersForDownload(document, choice);
  const footnotes = chapters.reduce(
    (total, chapter) => total + footnotesIn(chapter.draft_body).length,
    0,
  );
  return { chapters: chapters.length, footnotes };
}
