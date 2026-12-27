/**
 * Reads the chapters of a classic for the file, a few at a time (story S1-E5-31).
 *
 * It asks the reader's own get_chapter() for each one, so the file can never hold a text the reader
 * may not open. It never calls record_chapter_read(): a download isn't a read.
 * Who calls it: downloadClassic.ts. What it calls: the read function it is given.
 */
import type { ReaderChapter } from '@/features/reading/api/chapter';

/** How many chapters are asked for at once: quick for the reader, gentle on the database. */
const chaptersAtOnce = 4;
/** The rest before a chapter that didn't arrive is asked for once more. */
const restBeforeSecondTry = 1500;

/** A chapter with its whole text. */
export type WholeChapter = ReaderChapter & { body: string };

/** The download stopped at a chapter; the dialog names it. */
export class ChapterStopError extends Error {
  /** Where the chapter stands in the list, counted from 1. */
  readonly chapterNumber: number;

  constructor(chapterNumber: number, cause?: unknown) {
    super(`Chapter ${String(chapterNumber)} did not arrive.`, { cause });
    this.name = 'ChapterStopError';
    this.chapterNumber = chapterNumber;
  }
}

/** Whether the reader got the whole text, not a teaser, a question or a notice in its place. */
function isWhole(chapter: ReaderChapter | null): chapter is WholeChapter {
  if (chapter === null || chapter.missingTranslation !== null) return false;
  const isHeldBack =
    chapter.isTeaser ||
    chapter.appOnly ||
    chapter.adultGate !== null ||
    chapter.matureGate !== null;
  return !isHeldBack && chapter.body !== null && chapter.body.trim() !== '';
}

/** Reads one chapter; a dropped connection gets one more try. */
async function readWithSecondTry(
  read: () => Promise<ReaderChapter | null>,
): Promise<ReaderChapter | null> {
  try {
    return await read();
  } catch {
    await new Promise((resolve) => setTimeout(resolve, restBeforeSecondTry));
    return read();
  }
}

/**
 * Reads every chapter.
 *
 * @param codes - the chapters' codes in order
 * @param readChapter - reads one chapter by its code
 * @param progress - onChapter is called with how many have arrived; signal stops the reading
 * @returns the chapters in the same order
 * @throws ChapterStopError when a chapter doesn't arrive whole; an AbortError after Stop
 */
export async function readChapters(
  codes: string[],
  readChapter: (code: string) => Promise<ReaderChapter | null>,
  progress: { onChapter: (arrived: number) => void; signal: AbortSignal },
): Promise<WholeChapter[]> {
  const chapters = new Map<number, WholeChapter>();
  const waiting = [...codes.entries()];
  let hasStopped = false;

  /** Takes the next chapter off the list until none is left or something stops. */
  async function readNext(): Promise<void> {
    while (!hasStopped) {
      progress.signal.throwIfAborted();
      const next = waiting.shift();
      if (next === undefined) return;
      const [index, code] = next;
      const chapter = await readWithSecondTry(() => readChapter(code)).catch((error: unknown) => {
        throw new ChapterStopError(index + 1, error);
      });
      progress.signal.throwIfAborted();
      if (!isWhole(chapter)) throw new ChapterStopError(index + 1);
      chapters.set(index, chapter);
      progress.onChapter(chapters.size);
    }
  }

  try {
    await Promise.all(Array.from({ length: chaptersAtOnce }, readNext));
  } finally {
    // One chapter missing means no file, so the others stop asking.
    hasStopped = true;
  }
  return codes.map((_, index) => chapters.get(index)).filter((chapter) => chapter !== undefined);
}
