/**
 * The limits of a manuscript import (story S1-E3-31; Quinn and Sam, 31 Dec 2026).
 *
 * They keep a broken or hostile file from filling the memory or freezing the page. A normal book of
 * 300,000 words is about 10 MB unpacked, so a real manuscript stays far under them.
 * Who uses them: readManuscript.ts, unpackWordFile.ts, readWordFile.ts, textFile.ts and the import page.
 */

/** The largest file a writer may choose: 50 MB, as the page says. */
export const MAXIMUM_FILE_BYTES = 50 * 1024 * 1024;

/** The most text that may come out of a Word file, pictures not counted: 25 MB. */
export const MAXIMUM_TEXT_BYTES = 25 * 1024 * 1024;

/** The most parts a Word file may hold (each picture, style sheet and text is one part). */
export const MAXIMUM_PARTS = 2000;

/** How long reading may take before the page stops it: 30 seconds. */
export const MAXIMUM_READING_MILLISECONDS = 30_000;

/** The most pages a PDF may have (S1-E3-41; Sam, 2 Jan 2027). */
export const MAXIMUM_PDF_PAGES = 2000;

/** The most chapters one import may bring in. */
export const MAXIMUM_CHAPTERS = 200;
