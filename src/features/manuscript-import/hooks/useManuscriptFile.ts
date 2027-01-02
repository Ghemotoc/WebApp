/**
 * Reads the file a writer chose and finds its chapters (story S1-E3-31, board D24).
 *
 * The worker reads the file (readManuscript.ts); the parts that need the editor's code load only
 * once a file is chosen, so the page itself opens fast. The file stays on the writer's computer:
 * neither it nor its name is sent or logged.
 * Who calls it: useManuscriptImport. What it calls: readManuscript, manuscriptSections,
 * findChapters and makeReviewChapter.
 */
import { useEffect, useRef, useState } from 'react';

import { fileEnding } from '../lib/fileKind';
import type { FoundChapter } from '../lib/findChapters';
import { MAXIMUM_CHAPTERS } from '../lib/importLimits';
import type { FileProblem, LeftOut } from '../lib/manuscriptFile';
import { readManuscript } from '../lib/readManuscript';
import { restingPoints, type Rest } from '../lib/restingPoints';
import { makeReviewChapter, type ReviewChapter } from '../lib/reviewChapters';

/** A manuscript that was read. */
export interface ReadManuscript {
  fileName: string;
  chapters: ReviewChapter[];
  leftOut: LeftOut;
  /** False when no chapter heading was found, so everything is one chapter. */
  hasHeadings: boolean;
  /**
   * Only for a PDF: whether every line is kept, and the chapters the other way, for the switch on
   * the review page.
   */
  pdf?: { keepsLines: boolean; otherChapters: ReviewChapter[] };
}

/** What the reading needs to know about the story. */
export interface StoryOfFile {
  languageCode: string;
  /** True for a story of poems, which keeps the lines of a PDF. */
  isPoetry: boolean;
}

/** Why a file didn't work, with what its message needs. */
export type ShownProblem =
  { kind: FileProblem; extension: string } | { kind: 'tooMany'; count: number };

/** Writes each found chapter as it will be saved, with a rest between two. */
async function asReviewChapters(chapters: FoundChapter[], rest: Rest): Promise<ReviewChapter[]> {
  const reviewChapters: ReviewChapter[] = [];
  for (const { title, blocks } of chapters) {
    await rest();
    reviewChapters.push(makeReviewChapter(title, blocks));
  }
  return reviewChapters;
}

/** Turns a file into chapters, or says what is wrong with it. */
async function chaptersOfFile(
  file: File,
  { languageCode, isPoetry }: StoryOfFile,
  signal: AbortSignal,
): Promise<ReadManuscript | ShownProblem> {
  const extension = fileEnding(file.name);
  // Step 1: the worker reads the file.
  const answer = await readManuscript(file, languageCode, signal);
  if (answer.result === 'problem') return { kind: answer.problem, extension };
  // Step 2: the editor's own rules clean the text, and the chapters are found in it.
  const [{ manuscriptSections }, { findChapters }] = await Promise.all([
    import('../lib/manuscriptSections'),
    import('../lib/findChapters'),
  ]);
  signal.throwIfAborted();
  const rest = restingPoints(signal);
  /** The chapters of the file; for a PDF, with lines kept or joined. */
  const chaptersWith = async (keepsLines: boolean) => {
    const read = await manuscriptSections(answer.manuscript, answer.leftOut, rest, keepsLines);
    return { leftOut: read.leftOut, ...findChapters(read.sections, languageCode) };
  };
  // A poem keeps its lines unless the writer says otherwise (S1-E3-41).
  const keepsLines = isPoetry && answer.manuscript.form === 'pdf';
  const { chapters, hasHeadings, leftOut } = await chaptersWith(keepsLines);
  // Step 3: a file without text, and one with too many chapters, stop here.
  if (chapters.length === 0) return { kind: 'empty', extension };
  if (chapters.length > MAXIMUM_CHAPTERS) return { kind: 'tooMany', count: chapters.length };
  // Step 4: each chapter is written as it will be saved.
  const read = { fileName: file.name, leftOut, hasHeadings };
  const reviewChapters = await asReviewChapters(chapters, rest);
  if (answer.manuscript.form !== 'pdf') return { ...read, chapters: reviewChapters };
  const other = await chaptersWith(!keepsLines);
  const otherChapters = await asReviewChapters(other.chapters, rest);
  return { ...read, chapters: reviewChapters, pdf: { keepsLines, otherChapters } };
}

/**
 * Keeps the reading of one file at a time.
 *
 * @param story - its language, and whether it is a story of poems
 * @param onRead - called with the chapters once a file was read
 * @returns the name of the file being read (or null), the problem with the last one (or null),
 *   read(file), cancel() and wasCancelled
 */
export function useManuscriptFile(
  story: StoryOfFile,
  onRead: (manuscript: ReadManuscript) => void,
) {
  const [readingName, setReadingName] = useState<string | null>(null);
  const [problem, setProblem] = useState<ShownProblem | null>(null);
  const [wasCancelled, setWasCancelled] = useState(false);
  const reading = useRef<AbortController | null>(null);

  // Leaving the page stops the worker.
  useEffect(() => () => reading.current?.abort(), []);

  /** Reads a file; a second one takes the place of the first. */
  async function read(file: File) {
    reading.current?.abort();
    const controller = new AbortController();
    reading.current = controller;
    setProblem(null);
    setWasCancelled(false);
    setReadingName(file.name);
    try {
      const result = await chaptersOfFile(file, story, controller.signal);
      if (controller.signal.aborted) return;
      setReadingName(null);
      if ('kind' in result) setProblem(result);
      else onRead(result);
    } catch {
      // Cancel was pressed: cancel() has tidied up already.
      if (controller.signal.aborted) return;
      // Anything else, such as code that didn't load, counts as a file we couldn't read.
      setReadingName(null);
      setProblem({ kind: 'broken', extension: '' });
    }
  }

  return {
    readingName,
    problem,
    /** True after Cancel, so the focus can go back to "Choose a file". */
    wasCancelled,
    read: (file: File) => void read(file),
    cancel: () => {
      reading.current?.abort();
      setReadingName(null);
      setWasCancelled(true);
    },
  };
}
