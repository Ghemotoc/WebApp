/**
 * Finds where each chapter of a manuscript starts (story S1-E3-31; Robert, 31 Dec 2026).
 *
 * A chapter starts at a Heading 1, or at a line such as "Chapter 7" in the story's language. A
 * contents list at the front is left as text. No word is ever dropped: a heading without text goes
 * to the chapter after it. The writer checks the result on the review page before anything is saved.
 * Who calls it: hooks/useManuscriptFile.ts. What it calls: chapterLine.ts.
 */
import type { EditorNode } from '@/features/writing/lib/chapterMarkdown';
import { MAXIMUM_CHAPTER_TITLE_LENGTH } from '@/schemas/chapter';

import { chapterWordsFor, readChapterLine } from './chapterLine';
import type { ManuscriptSection } from './sectionBlocks';

/** A chapter as the review page first shows it. */
export interface FoundChapter {
  /** '' when the manuscript gives no title. */
  title: string;
  blocks: EditorNode[];
}

/** A chapter while it is being found. */
interface Start extends FoundChapter {
  /** The whole heading, as written. */
  heading: string;
  /** True for a Heading 1; false for a line with the word for chapter. */
  isHeadingOne: boolean;
}

/** So many chapter lines in a row, without text between them, are a contents list. */
const CONTENTS_LIST = 3;

/** The dots, tab or spaces before a page number in a contents list. */
const PAGE_NUMBER = /(?:\t|\.{2,}|…|\s{3,})\s*\d{1,4}\s*$/;

/** The longest line that is searched for a page number; no chapter heading is longer. */
const LONGEST_HEADING_LINE = 500;

/** The words of some nodes; footnotes and line breaks are left out. */
function wordsOf(nodes: EditorNode[]): string {
  return nodes.map((node) => node.text ?? '').join('');
}

/** A heading as a line of text in a chapter. */
function headingBlock(heading: string): EditorNode {
  return { type: 'heading', attrs: { level: 2 }, content: [{ type: 'text', text: heading }] };
}

/** Cuts the first line off a block: its words, and what is left of the block. */
function cutFirstLine(block: EditorNode): { line: string; rest: EditorNode[] } {
  const content = block.content ?? [];
  const breakAt = content.findIndex((node) => node.type === 'hardBreak');
  const firstLine = breakAt === -1 ? content : content.slice(0, breakAt);
  // A footnote on the heading stays at the top of the chapter.
  const notes = firstLine.filter((node) => node.type !== 'text');
  const after = [...notes, ...(breakAt === -1 ? [] : content.slice(breakAt + 1))];
  return {
    line: wordsOf(firstLine),
    rest: after.length === 0 ? [] : [{ type: 'paragraph', content: after }],
  };
}

/** Reads a block as the start of a chapter, or null for ordinary text. */
function startAtBlock(block: EditorNode, languageCode: string): Start | null {
  if (block.type !== 'paragraph' && block.type !== 'heading') return null;
  const { line, rest } = cutFirstLine(block);
  // A heading is short. The length is asked first, because the next pattern is slow on a long line.
  if (line.length > LONGEST_HEADING_LINE || PAGE_NUMBER.test(line)) return null;
  const chapterLine = readChapterLine(
    line,
    chapterWordsFor(languageCode),
    block.type === 'heading',
  );
  if (chapterLine === null) return null;
  const heading = line.replace(/\s+/g, ' ').trim();
  return { title: chapterLine.title, heading, blocks: rest, isHeadingOne: false };
}

/** Every possible start, in order; the first holds the text before any of them. */
function possibleStarts(sections: ManuscriptSection[], languageCode: string): Start[] {
  let current: Start = { title: '', heading: '', blocks: [], isHeadingOne: false };
  const starts = [current];
  /** Begins the next chapter. */
  const begin = (start: Start) => {
    current = start;
    starts.push(start);
  };
  for (const { heading, blocks } of sections) {
    if (heading !== null) {
      const chapterLine = readChapterLine(heading, chapterWordsFor(languageCode), true);
      const title = chapterLine?.title ?? heading;
      begin({ title, heading, blocks: [], isHeadingOne: true });
    }
    for (const block of blocks) {
      const start = startAtBlock(block, languageCode);
      if (start === null) current.blocks.push(block);
      else begin(start);
    }
  }
  return starts;
}

/** Cuts the starts into rows: chapter lines with no text between them share a row. */
function rowsOf(starts: Start[]): Start[][] {
  const rows: Start[][] = [];
  let previous: Start | undefined;
  for (const start of starts) {
    const isSameRow =
      previous?.heading !== '' && previous?.blocks.length === 0 && !start.isHeadingOne;
    if (isSameRow) rows[rows.length - 1]?.push(start);
    else rows.push([start]);
    previous = start;
  }
  return rows;
}

/** A line of a contents list as ordinary text. */
function listedBlocks({ heading, blocks }: Start): EditorNode[] {
  return [{ type: 'paragraph', content: [{ type: 'text', text: heading }] }, ...blocks];
}

/** Puts the lines of a contents list back into the text before them. */
function withoutContentsLists(starts: Start[]): Start[] {
  const kept: Start[] = [];
  for (const row of rowsOf(starts)) {
    if (row.length < CONTENTS_LIST) {
      kept.push(...row);
      continue;
    }
    // The line after the list can be the first real chapter: then the list names it already.
    const last = row.slice(-1);
    const others = row.slice(0, -1);
    const isRealStart = others.some((line) => line.heading === last[0]?.heading);
    const listed = isRealStart ? others : row;
    kept[kept.length - 1]?.blocks.push(...listed.flatMap(listedBlocks));
    if (isRealStart) kept.push(...last);
  }
  return kept;
}

/**
 * The text under a heading that had none of its own, joined with the chapter after it. Under
 * "Chapter 1" the heading "The long night" is that chapter's title, so the number alone can go.
 */
function joinWaiting(waiting: Start | null, start: Start): Start {
  const isJustNumber = waiting?.title === '' && start.title === start.heading;
  if (waiting === null || isJustNumber) return start;
  return { ...start, blocks: [headingBlock(waiting.heading), ...start.blocks] };
}

/** Joins each heading that has no text with the chapter after it. */
function joinEmptyStarts(starts: Start[]): Start[] {
  const joined: Start[] = [];
  let waiting: Start | null = null;
  // When the manuscript begins with a heading, there is no text before it.
  for (const start of starts.filter(({ heading, blocks }) => heading !== '' || blocks.length > 0)) {
    const next = joinWaiting(waiting, start);
    waiting = next.blocks.length === 0 ? next : null;
    if (waiting === null) joined.push(next);
  }
  // A heading at the very end, with nothing after it, goes to the last chapter.
  if (waiting !== null) joined[joined.length - 1]?.blocks.push(headingBlock(waiting.heading));
  return joined;
}

/** Cuts a title that is longer than a chapter's may be; the whole heading stays in the text. */
function withFittingTitle({ title, heading, blocks }: Start): FoundChapter {
  const letters = Array.from(title);
  if (letters.length <= MAXIMUM_CHAPTER_TITLE_LENGTH) return { title, blocks };
  const cutTitle = letters.slice(0, MAXIMUM_CHAPTER_TITLE_LENGTH).join('').trim();
  return { title: cutTitle, blocks: [headingBlock(heading), ...blocks] };
}

/** Under a chapter line without a title, a smaller heading is the title. */
function withTitleUnderneath(start: Start): Start {
  const [first, ...rest] = start.blocks;
  const isNamed = start.title !== '' || start.heading === '';
  if (isNamed || first?.type !== 'heading' || rest.length === 0) return start;
  const isOnlyWords = (first.content ?? []).every((node) => node.type === 'text');
  const title = wordsOf(first.content ?? []).trim();
  return isOnlyWords && title !== '' ? { ...start, title, blocks: rest } : start;
}

/**
 * The chapters of a manuscript.
 *
 * @param sections - the text from manuscriptSections()
 * @param languageCode - the story's language
 * @returns the chapters in order, and whether any heading was found; no chapters for a file without
 *   text
 */
export function findChapters(
  sections: ManuscriptSection[],
  languageCode: string,
): { chapters: FoundChapter[]; hasHeadings: boolean } {
  const lines = withoutContentsLists(possibleStarts(sections, languageCode));
  const starts = joinEmptyStarts(lines.map(withTitleUnderneath));
  return {
    chapters: starts.map(withFittingTitle),
    hasHeadings: starts.some((start) => start.heading !== ''),
  };
}
