/**
 * Tests for lib/missingParts.ts: a classic's contents with its missing parts in their place
 * (boards B21 and B22).
 */
import { describe, expect, it } from 'vitest';

import { chaptersOnly, contentsEntries, firstParts, partsInEntry } from './missingParts';

/** A made-up chapter: its position is its number. */
interface TestChapter {
  number: number;
  title: string;
}

const chapters: TestChapter[] = [
  { number: 1, title: 'Ghazal 1' },
  { number: 2, title: 'Ghazal 4' },
  { number: 3, title: 'Ghazal 12' },
];

const missing = [
  { afterPosition: 0, title: 'Opening' },
  { afterPosition: 1, title: 'Ghazal 2' },
  { afterPosition: 1, title: 'Ghazal 3' },
  ...[5, 6, 7, 8, 9, 10, 11].map((number) => ({ afterPosition: 2, title: `Ghazal ${number}` })),
];

/** The rows for the test work. */
function testRows() {
  return contentsEntries({ chapters, positionOf: (chapter) => chapter.number, missing });
}

describe('contents with missing parts', () => {
  it('puts each missing part after the chapter it follows, in the work’s order', () => {
    const labels = testRows().map((row) => {
      if (row.type === 'chapter') return row.chapter.title;
      if (row.type === 'missing') return `(${row.title})`;
      return `(${row.titles[0]} to ${row.titles[row.titles.length - 1]})`;
    });
    expect(labels).toEqual([
      '(Opening)',
      'Ghazal 1',
      '(Ghazal 2)',
      '(Ghazal 3)',
      'Ghazal 4',
      '(Ghazal 5 to Ghazal 11)',
      'Ghazal 12',
    ]);
  });

  it('folds three or more missing parts in a row, and shows one or two one by one', () => {
    const rows = testRows();
    expect(rows.filter((row) => row.type === 'missingRun')).toHaveLength(1);
    expect(rows.filter((row) => row.type === 'missing')).toHaveLength(3);
  });

  it('numbers every part of the work, missing ones included', () => {
    const last = testRows().at(-1);
    expect(last?.type === 'chapter' && last.partNumber).toBe(13);
  });

  it('lists the chapters only with the switch off', () => {
    expect(chaptersOnly(testRows()).map((row) => row.type)).toEqual([
      'chapter',
      'chapter',
      'chapter',
    ]);
  });

  it('cuts a folded run at the limit, so the parts shown never run past it', () => {
    const rows = testRows();
    // Opening, 1, 2, 3, 4 make five parts; three of the seven-part run fill the eight.
    const { shown, partsShown } = firstParts(rows, 8);
    expect(partsShown).toBe(8);
    expect(shown[shown.length - 1]).toMatchObject({
      type: 'missingRun',
      titles: ['Ghazal 5', 'Ghazal 6', 'Ghazal 7'],
    });
    expect(rows.map(partsInEntry).reduce((sum, count) => sum + count, 0)).toBe(13);
  });

  it('shows the last one or two parts of a cut run one by one, greyed out', () => {
    const { shown, partsShown } = firstParts(testRows(), 6);
    expect(partsShown).toBe(6);
    expect(shown[shown.length - 1]).toMatchObject({ type: 'missing', title: 'Ghazal 5' });
  });
});
