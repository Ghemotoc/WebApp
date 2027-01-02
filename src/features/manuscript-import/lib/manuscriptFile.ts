/**
 * What the background worker sends back to the page about a manuscript (story S1-E3-31).
 *
 * Who uses it: manuscriptWorker.ts makes these, readManuscript.ts and manuscriptSections.ts read
 * them. Nothing here ever goes to a log: it holds the writer's text (CLAUDE.md, privacy).
 */
import type { ManuscriptSection } from './sectionBlocks';

/** What was left out of the file, for the plain notes on the review page. */
export interface LeftOut {
  pictures: number;
  comments: number;
  /** True when the file held text deleted with tracked changes. */
  hasDeletedText: boolean;
}

/** One page of a book, or a saved web page. */
export interface WebPage {
  /** Its place in the book, for links from page to page; '' for a page on its own. */
  name: string;
  html: string;
  /** True for a page the book keeps out of the reading order, such as its notes. */
  isAside: boolean;
}

/** The text of a file, in the form its kind gives. */
export type ManuscriptText =
  /** A Word, OpenDocument or RTF file as HTML, not cleaned yet, its footnotes in a list at the end. */
  | { form: 'html'; html: string }
  /** A web page or the pages of a book, as their file wrote them (pagesHtml.ts). */
  | { form: 'pages'; pages: WebPage[]; styles: string[] }
  /** A Markdown or plain text file, already cut into editor blocks. */
  | { form: 'sections'; sections: ManuscriptSection[] }
  /** A PDF, both ways: wrapped lines joined into paragraphs, and every line kept (S1-E3-41). */
  | { form: 'pdf'; joined: ManuscriptSection[]; kept: ManuscriptSection[] };

/** Why a file can't be read; each has one plain message on the page. */
export type FileProblem =
  /** Another kind of file, known by its ending: .pages, .doc. */
  | 'kind'
  /** No ending we can name, or a content that doesn't match any kind. */
  | 'unknown'
  | 'password'
  /** A book that is locked against copying. */
  | 'locked'
  | 'broken'
  | 'empty'
  /** A PDF whose pages are pictures, with no text to read. */
  | 'noText'
  /** Over 50 MB. */
  | 'tooBig'
  /** Over 30 seconds. */
  | 'tooSlow'
  /** Too much text or too many parts for one import. */
  | 'tooLong';

/** The worker's answer. */
export type ManuscriptAnswer =
  | { result: 'read'; manuscript: ManuscriptText; leftOut: LeftOut }
  | { result: 'problem'; problem: FileProblem };

/** A fault with a known plain message; anything else counts as a broken file. */
export class ManuscriptProblem extends Error {
  /** Which message the writer sees. */
  readonly problem: FileProblem;

  constructor(problem: FileProblem) {
    super(problem);
    this.problem = problem;
  }
}

/** Nothing left out: text and Markdown files start here. */
export const nothingLeftOut: LeftOut = { pictures: 0, comments: 0, hasDeletedText: false };
