/**
 * "Download" on the Chapters page: one story as one file, made on this device and saved straight
 * away (bundle NEWLOOK-7a, board D19: "made on this device, nothing is emailed").
 *
 * The writer picks:
 *   - what: the whole story with its drafts, the published chapters only, or one chapter;
 *   - the format: Word (.docx), PDF or Markdown (.md).
 * Word and PDF come from the same shared builders as Download my data and Download my stories
 * (buildWordFiles(), so every copy of a story looks the same); Markdown from storyToMarkdown().
 * Unlike Download my stories (runStoriesExport.ts) nothing is uploaded, kept for seven days or
 * announced: the file goes from memory to the browser's downloads.
 * Who calls it: useStoryDownload. What it calls: api/dataExport.ts (the data file) and the libs
 * beside it. It is loaded only when the writer presses Download, so the Word and PDF
 * builders stay out of the Chapters page's own code.
 */
import type { DataExportDocument } from '../api/dataExport';

import { buildWordFiles, type DataExportRunOptions } from './runDataExport';
import { documentForChoice } from './storiesForData';
import { wordInputFrom } from './storiesForWord';
import {
  chaptersForDownload,
  type StoryDownloadChoice,
  type StoryDownloadFile,
  type StoryDownloadFormat,
} from './storyDownloadChoice';
import { storyToMarkdown } from './storyToMarkdown';

/** The file type and ending of each format. */
const FORMAT_FILES: Record<StoryDownloadFormat, { type: string; ending: string }> = {
  word: {
    type: 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    ending: 'docx',
  },
  pdf: { type: 'application/pdf', ending: 'pdf' },
  markdown: { type: 'text/markdown;charset=utf-8', ending: 'md' },
};

/**
 * The file's name: the story's slug, plus the chapter's number for one chapter ("-3"), and the
 * format's ending.
 *
 * @returns for example "under-the-lift.docx"
 */
function fileNameFor(slug: string, choice: StoryDownloadChoice): string {
  const base = slug.replace(/[^a-z0-9-]/gi, '-') || 'story';
  const part = choice.what === 'chapter' ? `-${String(choice.chapterPosition)}` : '';
  return `${base}${part}.${FORMAT_FILES[choice.format].ending}`;
}

/**
 * Makes the file, every step in order.
 *
 * @param document - the writer's data file (my_data_export())
 * @param choice - what the writer picked
 * @param options - the client, the translated words and the date format, as Download my data
 * @returns the file, ready to save
 * @throws Error with a plain message when the story or its chapters are not in the data file
 */
export async function makeStoryDownload(
  document: DataExportDocument,
  choice: StoryDownloadChoice,
  options: DataExportRunOptions,
): Promise<StoryDownloadFile> {
  // Step 1: narrow the data file to the story and the chosen chapters.
  const chapterIds = chaptersForDownload(document, choice).map((chapter) => chapter.id);
  if (chapterIds.length === 0) throw new Error('There are no chapters to put in the file.');
  const narrowed = documentForChoice(document, { storyId: choice.storyId, chapterIds });
  const input = wordInputFrom(narrowed, options.statusLabels);
  const entry = input.stories[0];
  if (entry === undefined) throw new Error('The story is not in the data file.');
  const fileName = fileNameFor(entry.slug, choice);
  const type = FORMAT_FILES[choice.format].type;
  // Step 2: Markdown is plain text, made here.
  if (choice.format === 'markdown') {
    const text = storyToMarkdown(entry.story, input.embeds, options.wordLabels);
    return { fileName, blob: new Blob([text], { type }) };
  }
  // Step 3: Word and PDF come from the shared builders, pictures included.
  const files = await buildWordFiles(input, options, new Set<string>(), [choice.format]);
  const file = files[0];
  if (file === undefined) throw new Error('The file could not be made.');
  return { fileName, blob: new Blob([Uint8Array.from(file.bytes)], { type }) };
}

/**
 * Hands a finished file to the browser's downloads, then lets the memory go.
 *
 * @param file - the file from makeStoryDownload()
 */
export function saveStoryDownload(file: StoryDownloadFile): void {
  const url = URL.createObjectURL(file.blob);
  const link = document.createElement('a');
  link.href = url;
  link.download = file.fileName;
  link.click();
  URL.revokeObjectURL(url);
}
