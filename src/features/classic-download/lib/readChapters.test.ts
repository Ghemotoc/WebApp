/** Tests for reading a classic's chapters for the file (story S1-E5-31). */
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import type { ReaderChapter } from '@/features/reading/api/chapter';

import { ChapterStopError, readChapters } from './readChapters';

/** A chapter as get_chapter() gives it, whole unless a test says otherwise. */
function wholeChapter(code: string, changes: Partial<ReaderChapter> = {}): ReaderChapter {
  return {
    title: code,
    body: `Text of ${code}`,
    isTeaser: false,
    appOnly: false,
    adultGate: null,
    matureGate: null,
    missingTranslation: null,
    ...changes,
  } as ReaderChapter;
}

const codes = ['c1', 'c2', 'c3', 'c4', 'c5', 'c6'];

/** The progress a test follows. */
function progress(signal = new AbortController().signal) {
  return { onChapter: vi.fn(), signal };
}

describe('readChapters', () => {
  beforeEach(() => vi.useFakeTimers({ shouldAdvanceTime: true, advanceTimeDelta: 500 }));
  afterEach(() => vi.useRealTimers());

  it('keeps the order of the book whatever arrives first', async () => {
    const following = progress();
    const read = async (code: string) => {
      await new Promise((resolve) => setTimeout(resolve, code === 'c1' ? 40 : 1));
      return wholeChapter(code);
    };
    const chapters = await readChapters(codes, read, following);
    expect(chapters.map((chapter) => chapter.title)).toEqual(codes);
    expect(following.onChapter).toHaveBeenCalledTimes(6);
    expect(following.onChapter).toHaveBeenLastCalledWith(6);
  });

  it('asks once more after a dropped connection', async () => {
    const read = vi
      .fn<(code: string) => Promise<ReaderChapter>>()
      .mockRejectedValueOnce(new Error('offline'))
      .mockImplementation((code) => Promise.resolve(wholeChapter(code)));
    await expect(readChapters(['c1'], read, progress())).resolves.toHaveLength(1);
    expect(read).toHaveBeenCalledTimes(2);
  });

  it('stops at a chapter that never arrives and names it', async () => {
    const read = (code: string) =>
      code === 'c2' ? Promise.reject(new Error('offline')) : Promise.resolve(wholeChapter(code));
    const run = readChapters(codes, read, progress());
    await expect(run).rejects.toBeInstanceOf(ChapterStopError);
    await expect(run).rejects.toMatchObject({ chapterNumber: 2 });
  });

  it.each([
    ['a teaser', { isTeaser: true }],
    ['an app-only chapter', { appOnly: true }],
    ['an empty chapter', { body: ' ' }],
    ['a chapter without its text', { body: null }],
  ])('makes no book out of %s', async (_name, changes) => {
    const read = (code: string) => Promise.resolve(wholeChapter(code, changes));
    await expect(readChapters(['c1'], read, progress())).rejects.toMatchObject({
      chapterNumber: 1,
    });
  });

  it('stops asking after Stop', async () => {
    const control = new AbortController();
    const read = vi.fn((code: string) => {
      control.abort();
      return Promise.resolve(wholeChapter(code));
    });
    const run = readChapters(codes, read, progress(control.signal));
    await expect(run).rejects.toMatchObject({ name: 'AbortError' });
    expect(read.mock.calls.length).toBeLessThanOrEqual(4);
  });
});
