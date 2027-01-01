/**
 * The words a writing guide shows, as plain paragraphs for the page's first HTML (stories GUIDES-3 and
 * S1-E11-126).
 *
 * What it is for: a search engine that doesn't run the app still reads the whole guide: its answer
 * line, intro, steps, the steps' visual blocks and its exercise.
 * Who calls it: server/guide-head.ts. What it calls: readGuideBlocks and the plain word helpers.
 */
import { plainWordsOf, textOf } from '../src/lib/searchWords';
import { readGuideBlocks, type GuideBlock } from '../src/schemas/guideBlocks';

/** A piece of the guide as the database holds it. */
type Piece = Record<string, unknown>;

/** A value as a piece, or an empty one when it is something else. */
function pieceOf(value: unknown): Piece {
  return typeof value === 'object' && value !== null ? (value as Piece) : {};
}

/** A value as a list, or an empty one. */
function listOf(value: unknown): unknown[] {
  return Array.isArray(value) ? value : [];
}

/** Several texts as one paragraph of plain words; the empty ones are left out. */
function joined(texts: readonly unknown[]): string {
  return texts
    .map((text) => plainWordsOf(textOf(text)))
    .filter((text) => text !== '')
    .join(' ');
}

/**
 * The words of one block, a paragraph for each of its parts. A line the writer crossed out is left
 * out, because plain words can't say that it is crossed out.
 *
 * @param block - the block
 * @returns the paragraphs; empty ones are dropped later
 */
function blockParagraphs(block: GuideBlock): string[] {
  switch (block.type) {
    case 'scenes':
      return [
        joined([block.question]),
        ...block.cards.map((card) =>
          joined([
            card.title,
            card.lineBefore,
            card.scene,
            card.source,
            ...(card.timePoints ?? []).flatMap((point) => [point.title, point.line]),
            ...(card.marks ?? []).map((mark) => mark.note),
          ]),
        ),
      ];
    case 'markedScene':
      return [joined([block.scene]), joined(block.marks.map((mark) => mark.note))];
    case 'filledCard':
      return [
        joined([block.name, block.line]),
        ...block.rows.map((row) => joined([row.label, row.text])),
      ];
    case 'lineInTime':
      return block.timePoints.map((point) => joined([point.title, point.line]));
    case 'checklist':
      return block.questions.map((question) => joined([question]));
    case 'pictureWithMarks':
      return [
        joined([block.caption]),
        ...(block.marks ?? []).map((mark) => joined([mark.title, mark.note, mark.source])),
      ];
  }
}

/** The words of one step: its heading with its text, then its blocks. */
function stepParagraphs(value: unknown): string[] {
  const step = pieceOf(value);
  return [
    joined([step.heading, step.body]),
    ...readGuideBlocks(step.blocks).flatMap(blockParagraphs),
  ];
}

/** The words of the exercise. The sample stays out: on the page it is closed until asked for. */
function exerciseParagraphs(value: unknown): string[] {
  const exercise = pieceOf(value);
  return [
    joined([exercise.title, exercise.limit]),
    joined([exercise.text]),
    ...listOf(exercise.rules).map((rule) => joined([rule])),
    joined([exercise.question]),
  ];
}

/**
 * The words a guide shows, as plain text.
 *
 * @param content - the guide's content, as the database holds it
 * @returns the paragraphs, in the order of the page
 */
export function guideParagraphs(content: Piece): string[] {
  const paragraphs = [
    textOf(content.subtitle) || textOf(content.summary),
    joined([content.intro]),
    ...listOf(content.steps).flatMap(stepParagraphs),
    ...exerciseParagraphs(content.tryIt),
  ];
  return paragraphs.filter((paragraph) => paragraph !== '');
}
