/**
 * Turns the lines of a PDF into headings and paragraphs (story S1-E3-41; Oscar, 2 Jan 2027).
 *
 * A PDF keeps lines, not paragraphs. Two results come out: "joined", where the lines that the
 * program wrapped become one paragraph again, and "kept", where every line stays a line, for poems.
 * A line that ends although the next word had room was ended by the writer, so even "joined" keeps
 * it: that is what saves a poem inside a story.
 * Who calls it: readPdf.ts. What it calls: pdfLines.ts, chapterLine.ts and sectionBlocks.ts.
 */
import type { EditorNode } from '@/features/writing/lib/chapterMarkdown';

import { chapterWordsFor, readChapterLine } from '../chapterLine';
import { headingWords, tidyBlocks, type ManuscriptSection } from '../sectionBlocks';

import { pdfLines } from './pdfLines';
import type { PdfLine, PdfPage } from './pdfTypes';

/** What the whole file usually looks like, to tell what stands out. */
interface UsualLook {
  /** The size of ordinary text. */
  size: number;
  /** Where an ordinary line starts. */
  left: number;
  /** The distance from one line to the next inside a paragraph. */
  spacing: number;
}

/** A line with its page and what it is. */
interface PlacedLine extends PdfLine {
  page: number;
  isHeading: boolean;
}

/** A paragraph or a heading while it is being built. */
interface Block {
  isHeading: boolean;
  /** The size of its first line. */
  size: number;
  lines: string[];
}

/** How a line goes on from the one before it. */
type Break = 'join' | 'newLine' | 'newBlock';

/** The end of a sentence, also before a closing quote mark. */
const SENTENCE_END = /[.!?:;…"”’»)。！？」』]$/;

/** A dash at the start of a line of talk. */
const TALK = /^[—–-]\s/;

/** A line with no letters or figures, such as "* * *". */
const ONLY_SIGNS = /^[^\p{L}\p{N}]+$/u;

/** The value that comes most often, or 0 for no values. */
function mostCommon(values: number[]): number {
  const counts = new Map<number, number>();
  for (const value of values) counts.set(value, (counts.get(value) ?? 0) + 1);
  return [...counts].sort((a, b) => b[1] - a[1])[0]?.[0] ?? 0;
}

/** The usual size, left edge and line spacing of the file. */
function usualLook(pages: PdfLine[][]): UsualLook {
  const lines = pages.flat();
  const spacings = pages.flatMap((page) =>
    page.slice(1).map((line, index) => Math.round((page[index]?.baseline ?? 0) - line.baseline)),
  );
  return {
    size: mostCommon(lines.map((line) => Math.round(line.size * 2) / 2)),
    left: mostCommon(lines.map((line) => Math.round(line.left))),
    spacing: mostCommon(spacings.filter((spacing) => spacing > 0)),
  };
}

/** Whether the next line's first word would still have fitted at the end of this one. */
function hadRoom(before: PdfLine, line: PdfLine): boolean {
  const letterWidth = (before.right - before.left) / Math.max(before.text.length, 1);
  const firstWord = /^\S+/.exec(line.text)?.[0] ?? '';
  // Languages written without spaces have no word to measure: one sign is enough.
  const length = /[\u3040-\u30ff\u3400-\u9fff\u0e00-\u0e7f]/.test(firstWord) ? 1 : firstWord.length;
  // One letter more for the space, and one for unlike letter widths.
  return before.right + letterWidth * (length + 2) < before.columnRight;
}

/** Whether a line stops well before the right edge, as a line of a poem does. */
function isShortLine(line: PdfLine): boolean {
  return line.right - line.left < (line.columnRight - line.left) * 0.75;
}

/** Whether a line clearly starts something new, by where it stands. */
function standsApart(before: PlacedLine, line: PlacedLine, usual: UsualLook): boolean {
  if (line.isHeading || before.isHeading) return true;
  if (ONLY_SIGNS.test(line.text) || ONLY_SIGNS.test(before.text)) return true;
  if (TALK.test(line.text)) return true;
  // Extra space above it.
  const isSamePage = before.page === line.page;
  if (isSamePage && before.baseline - line.baseline > usual.spacing * 1.35) return true;
  // An indented first line; right-to-left text starts at the other side, so it is not measured.
  const edge = isSamePage ? before.left : usual.left;
  return !line.isRightToLeft && line.left > edge + usual.size * 0.8;
}

/**
 * How a line goes on from the one before it. "isVerse" says that the block already holds lines the
 * writer ended, as a poem does.
 */
function breakBetween(
  before: PlacedLine,
  line: PlacedLine,
  usual: UsualLook,
  isVerse: boolean,
): Break {
  if (standsApart(before, line, usual)) return 'newBlock';
  if (before.isRightToLeft || !hadRoom(before, line)) return 'join';
  // The writer ended the line: after a whole sentence that is a paragraph, otherwise a verse.
  if (!SENTENCE_END.test(before.text)) return 'newLine';
  // A sentence can end in the middle of a poem: its short lines stay together.
  return isVerse && isShortLine(line) ? 'newLine' : 'newBlock';
}

/** Marks the headings: larger type, or a line such as "Chapter 3". */
function placedLines(pages: PdfLine[][], usual: UsualLook, languageCode: string): PlacedLine[] {
  const words = chapterWordsFor(languageCode);
  return pages.flatMap((lines, page) =>
    lines.map((line) => {
      const isLarger = line.size > usual.size * 1.15 && !ONLY_SIGNS.test(line.text);
      const isChapterLine = readChapterLine(line.text, words, false) !== null;
      return { ...line, page, isHeading: isLarger || isChapterLine };
    }),
  );
}

/** Whether a heading line only goes on with the heading above it: a title on two lines. */
function isSameTitle(before: PlacedLine, line: PlacedLine): boolean {
  const isSameLook = before.page === line.page && Math.abs(before.size - line.size) < 0.5;
  const isClose = before.baseline - line.baseline < line.size * 1.6;
  return before.isHeading && line.isHeading && isSameLook && isClose;
}

/** Adds one line to the blocks. */
function addLine(blocks: Block[], line: PlacedLine, how: Break) {
  const block = blocks.at(-1);
  if (block === undefined || how === 'newBlock') {
    blocks.push({ isHeading: line.isHeading, size: line.size, lines: [line.text] });
  } else if (how === 'newLine') {
    block.lines.push(line.text);
  } else {
    const end = block.lines.pop() ?? '';
    // A word cut by a hyphen at the end of a line is put back together.
    const isCutWord = /\p{Ll}[-‐\u00ad]$/u.test(end) && /^\p{Ll}/u.test(line.text);
    block.lines.push(isCutWord ? end.slice(0, -1) + line.text : `${end} ${line.text}`);
  }
}

/** The headings and paragraphs, with wrapped lines joined or every line kept. */
function blocksOf(lines: PlacedLine[], usual: UsualLook, keepsLines: boolean): Block[] {
  const blocks: Block[] = [];
  let before: PlacedLine | undefined;
  for (const line of lines) {
    let how: Break = 'newBlock';
    if (before !== undefined && isSameTitle(before, line)) how = 'join';
    else if (before !== undefined) {
      how = breakBetween(before, line, usual, (blocks.at(-1)?.lines.length ?? 0) > 1);
      if (keepsLines && how === 'join' && !line.isHeading) how = 'newLine';
    }
    addLine(blocks, line, how);
    before = line;
  }
  return blocks;
}

/** A block of lines as the editor's paragraph, with a line break between its lines. */
function paragraphOf(lines: string[]): EditorNode {
  const content = lines.flatMap((text, index): EditorNode[] =>
    index === 0 ? [{ type: 'text', text }] : [{ type: 'hardBreak' }, { type: 'text', text }],
  );
  return { type: 'paragraph', content };
}

/** Cuts the blocks into sections at the headings that start a chapter. */
function sectionsOf(blocks: Block[]): ManuscriptSection[] {
  // The size most headings have is a chapter's; a smaller heading stays inside its chapter.
  const headingSizes = blocks.filter((b) => b.isHeading).map((b) => Math.round(b.size));
  const chapterSize = mostCommon(headingSizes);
  let current: ManuscriptSection = { heading: null, blocks: [] };
  const sections = [current];
  for (const block of blocks) {
    const words = block.lines.join(' ');
    if (block.isHeading && Math.round(block.size) >= chapterSize) {
      current = { heading: headingWords(words), blocks: [] };
      sections.push(current);
    } else if (block.isHeading) {
      const content: EditorNode[] = [{ type: 'text', text: words }];
      current.blocks.push({ type: 'heading', attrs: { level: 2 }, content });
    } else {
      current.blocks.push(paragraphOf(block.lines));
    }
  }
  return sections.map(({ heading, blocks: found }) => ({ heading, blocks: tidyBlocks(found) }));
}

/** The text of a PDF, both ways. */
export interface PdfSections {
  joined: ManuscriptSection[];
  kept: ManuscriptSection[];
}

/**
 * The headings and paragraphs of a PDF.
 *
 * @param pages - the pages with their pieces of text
 * @param languageCode - the story's language, for the word for "chapter"
 * @returns the sections with wrapped lines joined, and with every line kept
 */
export function pdfSections(pages: PdfPage[], languageCode: string): PdfSections {
  const lines = pdfLines(pages);
  const usual = usualLook(lines);
  const placed = placedLines(lines, usual, languageCode);
  return {
    joined: sectionsOf(blocksOf(placed, usual, false)),
    kept: sectionsOf(blocksOf(placed, usual, true)),
  };
}
