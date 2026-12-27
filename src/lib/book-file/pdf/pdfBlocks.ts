/**
 * Draws a chapter's pieces as pdfmake content (story S1-E5-31): paragraphs, headings, scene breaks,
 * quotes, lists, a poem's stanzas, a play's speeches and the notes at the end.
 *
 * The look follows the reader and board B29c: the first paragraph starts at the edge and the ones
 * after it a little further in; a poem's or a play's long line wraps under itself.
 * Who calls it: pdfPages.ts. What it calls: paragraphToPdf().
 */
import type { Content } from 'pdfmake/interfaces';

import type { BookBlock, BookRun } from '../bookFileTypes';
import { paragraphToPdf, type ParagraphLook, type PdfPageSetup } from './pdfText';

/** The size of the story's text, in points. */
export const bodySize = 11;
/** The size of a footnote. */
const noteSize = 9;
/** The first line of a paragraph after another one. */
const firstLineIndent = 14;
/** How far a long line of a poem or a speech wraps under itself, and one step of a poem's indent. */
const hangingIndent = 14;
/** A quotation stands in from both sides. */
const quoteInset = 20;
/** Room for a list's dot, and for its number. */
const dotInset = 10;
const numberInset = 18;
/** The space after a stanza, a list or a scene break. */
const pieceGap = 11;
/** A stanza up to this many lines stays on one page. */
const linesKeptTogether = 14;
/** The width of the line between two scenes. */
const sceneLineWidth = 80;

/** Where a piece stands: the room beside it. */
interface Inset {
  start: number;
  end: number;
}

const noInset: Inset = { start: 0, end: 0 };

/** A paragraph's look with its insets. */
function lookWith(inset: Inset, look: Partial<ParagraphLook>): ParagraphLook {
  return { fontSize: bodySize, startInset: inset.start, endInset: inset.end, ...look };
}

/** A line that wraps under itself: a poem's line, a speech, a list's first paragraph. */
function hangingLook(inset: Inset, by: number, look: Partial<ParagraphLook>): ParagraphLook {
  return lookWith({ ...inset, start: inset.start + by }, { firstLineIndent: -by, ...look });
}

/** A heading inside the chapter. */
function headingToPdf(
  block: Extract<BookBlock, { kind: 'heading' }>,
  inset: Inset,
  setup: PdfPageSetup,
): Content {
  const runs = block.runs.map((run) => ({ ...run, isBold: true }));
  const look = lookWith(inset, {
    fontSize: block.level === 2 ? 14 : 12,
    align: block.isCentred ? 'center' : 'start',
    spaceBefore: 14,
    spaceAfter: 8,
  });
  return { stack: paragraphToPdf(runs, look, setup), unbreakable: true };
}

/** The short line between two scenes. */
function sceneBreakToPdf(setup: PdfPageSetup): Content {
  const start = (setup.textWidth - sceneLineWidth) / 2;
  const line = { type: 'line' as const, x1: start, y1: 0, x2: start + sceneLineWidth, y2: 0 };
  return { canvas: [{ ...line, lineWidth: 0.7 }], margin: [0, pieceGap + 4, 0, pieceGap + 4] };
}

/** A list: each item's first paragraph carries its mark or number. */
function listToPdf(
  block: Extract<BookBlock, { kind: 'list' }>,
  inset: Inset,
  setup: PdfPageSetup,
): Content[] {
  const listInset = block.isNumbered ? numberInset : dotInset;
  return block.items.flatMap((item, index) => {
    const mark = block.isNumbered ? `${block.firstNumber + index}. ` : '• ';
    const [first, ...others] = item;
    const itemInset = { ...inset, start: inset.start + listInset };
    const marked =
      first?.kind === 'paragraph'
        ? paragraphToPdf(
            [{ text: mark }, ...first.runs],
            hangingLook(inset, listInset, { spaceAfter: 4 }),
            setup,
          )
        : blocksToPdf(first === undefined ? [] : [first], setup, itemInset);
    return [...marked, ...blocksToPdf(others, setup, itemInset)];
  });
}

/** A stanza: one line under another, a short stanza kept on one page. */
function stanzaToPdf(
  block: Extract<BookBlock, { kind: 'stanza' }>,
  inset: Inset,
  setup: PdfPageSetup,
): Content[] {
  const lines = block.lines.flatMap((line, index) => {
    const spaceAfter = index === block.lines.length - 1 ? pieceGap : 0;
    const start = inset.start + line.indentSteps * hangingIndent;
    const look = block.isCentred
      ? lookWith(inset, { align: 'center', spaceAfter })
      : hangingLook({ ...inset, start }, hangingIndent, { spaceAfter });
    // An empty line keeps its height.
    const runs = line.runs.length === 0 ? [{ text: ' ' }] : line.runs;
    return paragraphToPdf(runs, look, setup);
  });
  return lines.length > linesKeptTogether ? lines : [{ stack: lines, unbreakable: true }];
}

/** A play's speech: the name in bold capitals, then the words. */
function speechRuns(name: string, runs: BookRun[]): BookRun[] {
  return [{ text: `${name.toLocaleUpperCase()}  `, isBold: true }, ...runs];
}

/** A play's direction, in italics. */
function directionToPdf(
  block: Extract<BookBlock, { kind: 'direction' }>,
  inset: Inset,
  setup: PdfPageSetup,
): Content[] {
  const runs = block.runs.map((run) => ({ ...run, isItalic: true }));
  const start = inset.start + (block.isCentred ? 0 : hangingIndent);
  const align = block.isCentred ? 'center' : 'start';
  return paragraphToPdf(runs, lookWith({ ...inset, start }, { align, spaceAfter: 6 }), setup);
}

/** The chapter's notes, under a short line. */
function notesToPdf(notes: string[], setup: PdfPageSetup): Content[] {
  const items = notes.flatMap((note, index) => {
    const look = hangingLook(noInset, hangingIndent, { fontSize: noteSize, spaceAfter: 3 });
    return paragraphToPdf([{ text: `${index + 1}. ${note}` }], look, setup);
  });
  return [sceneBreakToPdf(setup), ...items];
}

/** Content with the space of a piece under it. */
function withGapAfter(content: Content[]): Content {
  return { stack: content, margin: [0, 0, 0, pieceGap] };
}

/** The pieces that hold others, and a play's. */
function groupToPdf(
  block: Exclude<BookBlock, { kind: 'paragraph' | 'heading' | 'sceneBreak' }>,
  inset: Inset,
  setup: PdfPageSetup,
): Content[] {
  switch (block.kind) {
    case 'quote': {
      const quoteSides = { start: inset.start + quoteInset, end: inset.end + quoteInset };
      return [withGapAfter(blocksToPdf(block.blocks, setup, quoteSides))];
    }
    case 'list':
      return [withGapAfter(listToPdf(block, inset, setup))];
    case 'stanza':
      return stanzaToPdf(block, inset, setup);
    case 'speech': {
      const look = hangingLook(inset, hangingIndent, { spaceAfter: 6 });
      return paragraphToPdf(speechRuns(block.name, block.runs), look, setup);
    }
    case 'direction':
      return directionToPdf(block, inset, setup);
    case 'notes':
      return notesToPdf(block.notes, setup);
  }
}

/**
 * A chapter's pieces, one under another.
 *
 * @param blocks - the pieces in order
 * @param setup - what the whole file shares
 * @param inset - the room beside them; none at the top level
 * @returns the content
 */
export function blocksToPdf(
  blocks: BookBlock[],
  setup: PdfPageSetup,
  inset: Inset = noInset,
): Content[] {
  return blocks.flatMap((block, index) => {
    if (block.kind === 'heading') return [headingToPdf(block, inset, setup)];
    if (block.kind === 'sceneBreak') return [sceneBreakToPdf(setup)];
    if (block.kind !== 'paragraph') return groupToPdf(block, inset, setup);
    // Only a paragraph right after another one starts further in.
    const followsParagraph = blocks[index - 1]?.kind === 'paragraph';
    const isLastBeforeAnother = index < blocks.length - 1 && !isTextBefore(blocks[index + 1]);
    return paragraphToPdf(
      block.runs,
      lookWith(inset, {
        firstLineIndent: followsParagraph ? firstLineIndent : 0,
        spaceAfter: isLastBeforeAnother ? pieceGap : 0,
      }),
      setup,
    );
  });
}

/** Whether the next piece follows a paragraph without a gap of its own. */
function isTextBefore(next: BookBlock | undefined): boolean {
  return next?.kind === 'paragraph' || next?.kind === 'heading' || next?.kind === 'sceneBreak';
}
