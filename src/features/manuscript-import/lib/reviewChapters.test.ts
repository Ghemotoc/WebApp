/**
 * Tests what a writer can do with the found chapters before they are saved (S1-E3-31): rename,
 * join, leave out and split.
 */
import { describe, expect, it } from 'vitest';

import type { EditorNode } from '@/features/writing/lib/chapterMarkdown';

import {
  chapterAbove,
  firstWordsOf,
  isTooLong,
  joinWithAbove,
  leaveOut,
  makeReviewChapter,
  renameChapter,
} from './reviewChapters';
import { splitChapter, splitPointsOf, suggestedPoint } from './splitChapter';

/** A paragraph of plain text. */
const paragraph = (text: string): EditorNode => ({
  type: 'paragraph',
  content: [{ type: 'text', text }],
});
const sceneBreak: EditorNode = { type: 'horizontalRule' };

/** Three small chapters. */
const threeChapters = () => [
  makeReviewChapter('One', [paragraph('First words.')]),
  makeReviewChapter('Two', [paragraph('Second words.')]),
  makeReviewChapter('', [paragraph('Third words.')]),
];

/** The place at an index, which the test knows is there. */
function at<Item>(items: Item[], index: number): Item {
  const item = items[index];
  if (item === undefined) throw new Error(`Nothing at ${index}.`);
  return item;
}

describe('the review list', () => {
  it('shows a chapter with its words, its first words and the text that is saved', () => {
    const chapter = makeReviewChapter('One', [
      paragraph('The lamp was on.'),
      paragraph('She sat.'),
    ]);
    expect(chapter.words).toBe(6);
    expect(chapter.firstWords).toBe('The lamp was on.');
    expect(chapter.body).toBe('The lamp was on.\n\nShe sat.');
  });

  it('cuts the first words after a whole word, and after any letter in Japanese', () => {
    expect(firstWordsOf('word '.repeat(40))).toBe(`${'word '.repeat(17)}word…`);
    expect(firstWordsOf(`${'word '.repeat(17)}end. ${'word '.repeat(9)}`)).toMatch(/word end…$/);
    expect(firstWordsOf('猫'.repeat(200))).toBe(`${'猫'.repeat(90)}…`);
  });

  it('renames a chapter and keeps its ID', () => {
    const chapters = threeChapters();
    const renamed = renameChapter(chapters, at(chapters, 1).id, '  The   storm ');
    expect(at(renamed, 1)).toMatchObject({ id: at(chapters, 1).id, title: 'The storm' });
  });

  it('joins a chapter with the one above and keeps its title as a heading', () => {
    const chapters = threeChapters();
    const joined = joinWithAbove(chapters, at(chapters, 1).id);
    expect(joined).toHaveLength(2);
    expect(at(joined, 0)).toMatchObject({
      id: at(chapters, 0).id,
      title: 'One',
      body: 'First words.\n\n## Two\n\nSecond words.',
    });
  });

  it('never joins a chapter with one that is left out', () => {
    const chapters = threeChapters();
    const list = leaveOut(chapters, at(chapters, 1).id, true);
    expect(chapterAbove(list, at(chapters, 2).id)?.title).toBe('One');
    const joined = joinWithAbove(list, at(chapters, 2).id);
    expect(joined.map(({ title, isLeftOut }) => [title, isLeftOut])).toEqual([
      ['One', false],
      ['Two', true],
    ]);
    expect(at(joined, 0).body).toBe('First words.\n\nThird words.');
  });

  it('has nothing above the first chapter', () => {
    const chapters = threeChapters();
    expect(chapterAbove(chapters, at(chapters, 0).id)).toBeUndefined();
    expect(joinWithAbove(chapters, at(chapters, 0).id)).toBe(chapters);
  });

  it('calls a chapter too long only while it will be saved', () => {
    const long = makeReviewChapter('Long', [paragraph('a'.repeat(100_001))]);
    expect(isTooLong(long)).toBe(true);
    expect(isTooLong({ ...long, isLeftOut: true })).toBe(false);
    expect(isTooLong(makeReviewChapter('Full', [paragraph('a'.repeat(100_000))]))).toBe(false);
  });
});

describe('splitting a chapter', () => {
  it('splits at a scene break, which the new chapter replaces', () => {
    const blocks = [paragraph('One.'), paragraph('Two.'), sceneBreak, paragraph('Three.')];
    const chapter = makeReviewChapter('Storm', blocks);
    const points = splitPointsOf(blocks);
    expect(points.map((point) => [point.firstWords, point.isAfterSceneBreak])).toEqual([
      ['Two.', false],
      ['Three.', true],
    ]);
    const parts = splitChapter([chapter], chapter.id, at(points, 1), 'Storm, part 2');
    expect(parts.map(({ title, body }) => [title, body])).toEqual([
      ['Storm', 'One.\n\nTwo.'],
      ['Storm, part 2', 'Three.'],
    ]);
    expect(at(parts, 0).id).toBe(chapter.id);
    expect(at(parts, 1).id).not.toBe(chapter.id);
  });

  it('suggests the scene break nearest the middle, else the paragraph nearest the middle', () => {
    const text = paragraph('x'.repeat(100));
    const withBreak = [text, text, text, sceneBreak, text, text, text, text];
    expect(suggestedPoint(withBreak, splitPointsOf(withBreak))?.block).toBe(4);
    const breakAtTheEnd = [text, text, text, text, text, text, text, sceneBreak, text];
    expect(suggestedPoint(breakAtTheEnd, splitPointsOf(breakAtTheEnd))?.block).toBe(4);
  });

  it('offers no place in a chapter of one short paragraph', () => {
    expect(splitPointsOf([paragraph('One. Two.')])).toEqual([]);
    expect(splitPointsOf([sceneBreak, paragraph('One.')])).toEqual([]);
  });

  it('splits one huge paragraph after a sentence without losing a word', () => {
    const sentences = Array.from({ length: 3000 }, (_, index) => `Sentence number ${index}.`);
    const blocks: EditorNode[] = [
      {
        type: 'paragraph',
        content: [
          { type: 'text', text: `${sentences.slice(0, 1000).join(' ')} ` },
          { type: 'text', marks: [{ type: 'italic' }], text: sentences.slice(1000).join(' ') },
        ],
      },
    ];
    const chapter = makeReviewChapter('', blocks);
    const points = splitPointsOf(blocks);
    const point = suggestedPoint(blocks, points);
    if (point === undefined) throw new Error('No place was offered.');
    const parts = splitChapter([chapter], chapter.id, point, '');
    expect(parts).toHaveLength(2);
    expect(at(parts, 1).firstWords).toMatch(/^Sentence number \d+\./);
    expect(parts.map(({ body }) => body.replaceAll('*', '')).join(' ')).toBe(sentences.join(' '));
    for (const { body } of parts) expect(body.length).toBeGreaterThan(chapter.body.length / 3);
  });
});
