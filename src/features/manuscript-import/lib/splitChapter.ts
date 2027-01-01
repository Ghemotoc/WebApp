/**
 * Splits one chapter in two on the review page (story S1-E3-31, board D26).
 *
 * The second part can start at any paragraph. A scene break just before it is dropped, because the
 * new chapter takes its place. A very long paragraph can also be split after a sentence, so that a
 * file without paragraphs can always be brought under the limit.
 * Who calls it: SplitChapterDialog and hooks/useReview.ts. What it calls: reviewChapters.ts.
 */
import type { EditorNode } from '@/features/writing/lib/chapterMarkdown';

import { firstWordsOf, makeReviewChapter, textOfNode, type ReviewChapter } from './reviewChapters';

/** From this many characters on, a paragraph offers its sentences too. */
const LONG_PARAGRAPH = 10_000;

/** Inside a long paragraph, the places offered are at least this many characters apart. */
const SENTENCE_STEP = 500;

/** The end of a sentence and the space after it, in the scripts the site writes in. */
const SENTENCE_END = /[.!?…]["'”’»)\]]*\s+|[。！？]["'”’»」』)\]]*/g;

/** A place inside a paragraph: a piece of its text and how far into it. */
interface TextPlace {
  node: number;
  offset: number;
}

/** A place where the second part can start. */
export interface SplitPoint {
  /** Names the place in the list of choices. */
  key: string;
  /** The block the second part starts with, or starts inside. */
  block: number;
  /** Null for the start of the block. */
  inside: TextPlace | null;
  firstWords: string;
  isAfterSceneBreak: boolean;
  /** How much text comes before it, in characters; only used to find the middle. */
  textBefore: number;
}

/** The places inside one long paragraph. */
function pointsInside(paragraph: EditorNode, block: number, textBefore: number): SplitPoint[] {
  const points: SplitPoint[] = [];
  const pieces = (paragraph.content ?? []).map(textOfNode);
  let passed = 0;
  let lastPlace = 0;
  for (const [node, piece] of pieces.entries()) {
    for (const end of piece.matchAll(SENTENCE_END)) {
      const offset = end.index + end[0].length;
      const words = piece.slice(offset) + pieces.slice(node + 1).join('');
      if (passed + offset - lastPlace < SENTENCE_STEP || words.trim() === '') continue;
      lastPlace = passed + offset;
      points.push({
        key: `${block}-${node}-${offset}`,
        block,
        inside: { node, offset },
        firstWords: firstWordsOf(words.slice(0, 400)),
        isAfterSceneBreak: false,
        textBefore: textBefore + lastPlace,
      });
    }
    passed += piece.length;
  }
  return points;
}

/**
 * Every place where a chapter can be split.
 *
 * @param blocks - the chapter's text
 * @returns the places in order; empty for a chapter of one short paragraph
 */
export function splitPointsOf(blocks: EditorNode[]): SplitPoint[] {
  const points: SplitPoint[] = [];
  let textBefore = 0;
  // Until some text has passed, there would be nothing in the first part.
  let hasTextBefore = false;
  for (const [index, block] of blocks.entries()) {
    const text = textOfNode(block);
    if (text.trim() === '') continue;
    if (hasTextBefore) {
      points.push({
        key: String(index),
        block: index,
        inside: null,
        firstWords: firstWordsOf(text.slice(0, 400)),
        isAfterSceneBreak: blocks[index - 1]?.type === 'horizontalRule',
        textBefore,
      });
    }
    hasTextBefore = true;
    if (block.type === 'paragraph' && text.length > LONG_PARAGRAPH) {
      points.push(...pointsInside(block, index, textBefore));
    }
    textBefore += text.length;
  }
  return points;
}

/** The place nearest the middle. */
function nearestTo(middle: number, points: SplitPoint[]): SplitPoint | undefined {
  return points.toSorted(
    (a, b) => Math.abs(a.textBefore - middle) - Math.abs(b.textBefore - middle),
  )[0];
}

/**
 * The place the dialog opens at: the scene break nearest the middle, or the paragraph nearest the
 * middle when no scene break is in the middle half. So a chapter that is too long is often fixed
 * with one press.
 *
 * @param blocks - the chapter's text
 * @param points - its places, from splitPointsOf()
 * @returns the place, or undefined when there is none
 */
export function suggestedPoint(blocks: EditorNode[], points: SplitPoint[]): SplitPoint | undefined {
  const length = blocks.reduce((sum, block) => sum + textOfNode(block).length, 0);
  const nearestBreak = nearestTo(
    length / 2,
    points.filter((point) => point.isAfterSceneBreak),
  );
  const isNearMiddle =
    nearestBreak !== undefined &&
    nearestBreak.textBefore > length / 4 &&
    nearestBreak.textBefore < (length * 3) / 4;
  return isNearMiddle ? nearestBreak : nearestTo(length / 2, points);
}

/** Cuts a paragraph at a place in its text. */
function cutParagraph(paragraph: EditorNode, place: TextPlace): [EditorNode, EditorNode] {
  const content = paragraph.content ?? [];
  const cutNode = content[place.node];
  const text = cutNode?.text ?? '';
  /** The cut piece of text with other words, or nothing when no words are left. */
  const withText = (words: string): EditorNode[] =>
    cutNode === undefined || words === '' ? [] : [{ ...cutNode, text: words }];
  return [
    {
      ...paragraph,
      content: [
        ...content.slice(0, place.node),
        ...withText(text.slice(0, place.offset).trimEnd()),
      ],
    },
    {
      ...paragraph,
      content: [...withText(text.slice(place.offset)), ...content.slice(place.node + 1)],
    },
  ];
}

/**
 * Cuts a chapter's text in two.
 *
 * @param blocks - the text
 * @param point - where the second part starts
 * @returns the two parts
 */
export function splitBlocks(
  blocks: EditorNode[],
  point: SplitPoint,
): { first: EditorNode[]; second: EditorNode[] } {
  const block = blocks[point.block];
  if (point.inside !== null && block !== undefined) {
    const [before, after] = cutParagraph(block, point.inside);
    return {
      first: [...blocks.slice(0, point.block), before],
      second: [after, ...blocks.slice(point.block + 1)],
    };
  }
  const firstEnd = point.isAfterSceneBreak ? point.block - 1 : point.block;
  return { first: blocks.slice(0, firstEnd), second: blocks.slice(point.block) };
}

/**
 * Puts the two parts of a split chapter in the list.
 *
 * @param chapters - the list
 * @param id - the chapter that is split
 * @param point - where its second part starts
 * @param secondTitle - the second part's title
 * @returns the new list; the first part keeps the chapter's ID and title
 */
export function splitChapter(
  chapters: ReviewChapter[],
  id: string,
  point: SplitPoint,
  secondTitle: string,
): ReviewChapter[] {
  return chapters.flatMap((chapter) => {
    if (chapter.id !== id) return [chapter];
    const { first, second } = splitBlocks(chapter.blocks, point);
    return [
      { ...makeReviewChapter(chapter.title, first), id: chapter.id },
      makeReviewChapter(secondTitle.replace(/\s+/g, ' ').trim(), second),
    ];
  });
}
