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

/** The text of a file, in the form its kind gives. */
export type ManuscriptText =
  /** A Word file as HTML, not cleaned yet, with its footnotes in place (footnotePlaces.ts). */
  | { form: 'html'; html: string }
  /** A Markdown or plain text file, already cut into editor blocks. */
  | { form: 'sections'; sections: ManuscriptSection[] };

/** Why a file can't be read; each has one plain message on the page. */
export type FileProblem =
  /** Another kind of file, known by its ending: .pages, .doc, .pdf. */
  | 'kind'
  /** No ending we can name, or a content that doesn't match any kind. */
  | 'unknown'
  | 'password'
  | 'broken'
  | 'empty'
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
