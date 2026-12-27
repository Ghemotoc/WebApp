/**
 * The plan of a downloaded classic: which pages the file has, in order, and what stands on each
 * (story S1-E5-31: readers download a classic as an EPUB or a PDF).
 *
 * Both file makers draw the same plan, so the EPUB and the PDF of a book always say the same. The
 * plan holds finished words only: it is worked out once, before either maker starts. The apps can
 * draw the same plan later (S1-E16-32).
 * Who makes it: planBookFile() and chapterToBlocks(). Who reads it: bookFileToEpub() and
 * bookFileToPdf().
 */
import type { CastMember } from '@/schemas/playCast';

/** A piece of a line in one look. A line break inside a paragraph is a "\n" in the text. */
export interface BookRun {
  text: string;
  isBold?: boolean;
  isItalic?: boolean;
  /** The full address, when the words are a link. */
  link?: string;
  /** Set for a footnote's raised number; the note stands in the chapter's "notes" block. */
  noteNumber?: number;
}

/** One line of a poem and how far it is moved in (0 to 4 steps). */
export interface BookPoemLine {
  indentSteps: number;
  runs: BookRun[];
}

/** One piece of a chapter's text. */
export type BookBlock =
  | { kind: 'paragraph'; runs: BookRun[] }
  | { kind: 'heading'; level: 2 | 3; isCentred: boolean; runs: BookRun[] }
  | { kind: 'sceneBreak' }
  | { kind: 'quote'; blocks: BookBlock[] }
  | { kind: 'list'; isNumbered: boolean; firstNumber: number; items: BookBlock[][] }
  | { kind: 'stanza'; isCentred: boolean; lines: BookPoemLine[] }
  | { kind: 'speech'; name: string; runs: BookRun[] }
  | { kind: 'direction'; isCentred: boolean; runs: BookRun[] }
  | { kind: 'notes'; notes: string[] };

/** A chapter's heading: its place ("Chapter 3") above its own title. One of the two may be missing. */
export interface BookHeading {
  place: string | null;
  title: string | null;
}

/** One line of the contents. */
export interface BookContentsEntry {
  /** The chapter's number, drawn before the title; null for a prologue or another named part. */
  number: number | null;
  title: string;
  /** Which chapter page it opens, counted from 0. */
  chapterIndex: number;
}

/** One page of the file, or one run of pages for a chapter. */
export type BookPage =
  | { kind: 'cover'; description: string }
  | {
      kind: 'title';
      title: string;
      author: string;
      /** Only in a file with one chapter. */
      chapter: BookHeading | null;
      /** "Translated by …", or null. */
      translatorLine: string | null;
      /** The product's name, at the foot of the page. */
      madeBy: string;
    }
  | { kind: 'publisher'; paragraphs: BookRun[][] }
  | { kind: 'contents'; heading: string; entries: BookContentsEntry[] }
  | {
      kind: 'chapter';
      heading: BookHeading;
      /** A play's characters, before the first chapter that is a play; null everywhere else. */
      cast: { heading: string; members: CastMember[] } | null;
      blocks: BookBlock[];
    }
  | { kind: 'last'; line: string; link: { text: string; url: string } };

/** The whole file. */
export interface BookFilePlan {
  title: string;
  author: string;
  /** The book's own language and which way it runs. */
  languageCode: string;
  isRightToLeft: boolean;
  /** The language of the words around the book: the publisher's page, the contents, the last page. */
  wordsLanguageCode: string;
  /** Which way those words run. Worked out here, because the file makers run in a worker. */
  isWordsRightToLeft: boolean;
  /**
   * The file's own name for e-readers: the book's public address, or the chapter's. It is the same
   * for every reader, so it says nothing about who downloaded it.
   */
  identifier: string;
  /**
   * When the text last changed on the site. EPUB asks for a date, and the day of the download must
   * not be in the file (Vera, PRIVACY, 27 Dec 2026).
   */
  textChangedAt: string;
  pages: BookPage[];
}

/** The cover as a picture. */
export interface BookCoverPicture {
  data: Uint8Array;
  type: 'png' | 'jpg';
  width: number;
  height: number;
}
