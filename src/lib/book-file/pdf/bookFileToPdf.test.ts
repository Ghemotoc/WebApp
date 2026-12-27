/**
 * Tests for the PDF of a downloaded classic (story S1-E5-31): real files built with the real
 * fonts, for prose, poems and plays, for Hebrew, Arabic and Thai, and the same on every day.
 */
import { readFile } from 'node:fs/promises';
import path from 'node:path';

import { afterEach, describe, expect, it, vi } from 'vitest';

import { exampleChapters, exampleFacts, exampleWords } from '../bookFileExample';
import type { BookCoverPicture } from '../bookFileTypes';
import { planBookFile, type BookFacts } from '../planBookFile';
import { bookFileToPdf } from './bookFileToPdf';
import type { FontLoader } from './loadBookPdf';
import { planForPdf } from './planForPdf';

/** Reads a font from the disk, as the site would send it. */
const fontFromDisk: FontLoader = async (file) =>
  new Uint8Array(await readFile(path.join(import.meta.dirname, 'fonts', `${file}.ttf`)));

/** A tiny gray JPEG, as a cover. */
const cover: BookCoverPicture = {
  data: Uint8Array.from(
    atob(
      '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAFA3PEY8MlBGQUZaVVBfeMiCeG5uePWvuZHI////////////////////////////////////////////////////wAALCAADAAIBAREA/8QAFAABAAAAAAAAAAAAAAAAAAAAA//EABQQAQAAAAAAAAAAAAAAAAAAAAD/2gAIAQEAAD8Ad//Z',
    ),
    (letter) => letter.charCodeAt(0),
  ),
  type: 'jpg',
  width: 2,
  height: 3,
};

/** A PDF of the example book, or of one chapter of other words. */
async function pdfOf(changes: Partial<BookFacts> = {}, words?: string): Promise<Uint8Array> {
  const chapters =
    words === undefined
      ? exampleChapters
      : exampleChapters.slice(0, 1).map((chapter) => ({ ...chapter, markdown: words }));
  const answer = planForPdf(planBookFile({ ...exampleFacts, ...changes }, chapters, exampleWords));
  if (!answer.canBePdf) throw new Error(`No PDF: ${answer.reason}`);
  return bookFileToPdf(answer.pdf, cover, fontFromDisk);
}

/** The file's bytes as letters, to look into its plain parts. */
function plainPartsOf(file: Uint8Array): string {
  return new TextDecoder('latin1').decode(file);
}

afterEach(() => {
  vi.useRealTimers();
});

describe('bookFileToPdf', () => {
  it('builds an A5 file with the cover, front pages, contents, chapters and last page', async () => {
    const file = plainPartsOf(await pdfOf());
    expect(file.startsWith('%PDF-')).toBe(true);
    expect(file.match(/\/Type \/Page\b/g)).toHaveLength(8);
    expect(file).toContain('/MediaBox [0 0 419.53 595.28]');
  });

  it('is the same file on every day and says when the text changed', async () => {
    vi.useFakeTimers({ toFake: ['Date'], now: new Date('2027-01-05T10:00:00Z') });
    const first = await pdfOf();
    vi.setSystemTime(new Date('2027-03-09T21:30:00Z'));
    const second = await pdfOf();
    expect(plainPartsOf(first)).toBe(plainPartsOf(second));
    expect(plainPartsOf(first)).toContain('D:20261220081530Z');
    expect(plainPartsOf(first)).not.toContain('D:2027');
  });

  it.each([
    ['he', 'שלום (עולם) 12, Paris.'],
    ['ar', 'قال الرجل: «مرحبا» في عام ١٨٦٢.'],
    ['th', 'สวัสดีชาวโลก วันนี้ฝนตก'],
    ['hi', 'नदी बहती है।'],
    ['ka', 'მდინარე მიედინება.'],
  ])('builds a book in "%s"', async (languageCode, words) => {
    const file = await pdfOf({ languageCode }, `${words}\n\n${words}`);
    expect(plainPartsOf(file).startsWith('%PDF-')).toBe(true);
  });
});
