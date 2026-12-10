/**
 * Tests for lib/boardColumns.ts: the board's columns, moves and chapter numbers (S1-E17-19).
 */
import { describe, expect, it } from 'vitest';

import type { StorylineAct, StorylineChapter } from '../api/storyline';

import {
  boardColumns,
  chapterNumbers,
  chaptersAfterMove,
  orderAfterMove,
  waitingMoveSummary,
} from './boardColumns';

/** A chapter in an act (or none). */
function chapter(code: string, actId: string | null, kind = 'chapter'): StorylineChapter {
  return {
    code,
    position: 0,
    title: code,
    status: 'draft',
    kind: kind as StorylineChapter['kind'],
    planningStatus: 'idea',
    povCharacterId: null,
    povIsNarrator: false,
    actId,
    wordCount: 0,
    wordTarget: null,
    worldDate: '',
    worldSort: null,
  };
}

const acts: StorylineAct[] = [
  { id: 'one', name: 'Act I', position: 1 },
  { id: 'two', name: 'Act II', position: 2 },
  { id: 'three', name: 'Act III', position: 3 },
];
const book = [chapter('a', 'one'), chapter('b', 'one'), chapter('c', 'two'), chapter('d', null)];

describe('boardColumns', () => {
  it('puts each chapter in its act, in book order, with "No act" last', () => {
    const columns = boardColumns(book, acts);
    expect(columns.map((column) => column.chapters.map((each) => each.code))).toEqual([
      ['a', 'b'],
      ['c'],
      [],
      ['d'],
    ]);
    expect(columns[3]?.actId).toBeNull();
  });

  it('puts a chapter whose act is gone under "No act"', () => {
    const columns = boardColumns([chapter('x', 'gone')], acts);
    expect(columns[3]?.chapters.map((each) => each.code)).toEqual(['x']);
  });
});

describe('orderAfterMove', () => {
  it('moves a chapter earlier inside its act', () => {
    expect(orderAfterMove(book, acts, 'b', { actId: 'one', index: 0 })).toEqual([
      'b',
      'a',
      'c',
      'd',
    ]);
  });

  it('moves a chapter to the end of another act', () => {
    expect(orderAfterMove(book, acts, 'a', { actId: 'two', index: 1 })).toEqual([
      'b',
      'c',
      'a',
      'd',
    ]);
  });

  it('moves a chapter into an empty act after the earlier acts’ chapters', () => {
    expect(orderAfterMove(book, acts, 'a', { actId: 'three', index: 0 })).toEqual([
      'b',
      'c',
      'a',
      'd',
    ]);
  });

  it('puts a chapter first when it goes to an empty first act', () => {
    const loose = [chapter('a', null), chapter('b', null)];
    expect(orderAfterMove(loose, acts, 'b', { actId: 'one', index: 0 })).toEqual(['b', 'a']);
  });

  it('moves a chapter to the start of "No act"', () => {
    expect(orderAfterMove(book, acts, 'a', { actId: null, index: 0 })).toEqual([
      'b',
      'c',
      'a',
      'd',
    ]);
  });
});

describe('chapterNumbers', () => {
  it('numbers only chapters, so a prologue leaves the first chapter as Chapter 1', () => {
    const numbers = chapterNumbers([
      chapter('p', null, 'prologue'),
      chapter('a', null),
      chapter('i', null, 'interlude'),
      chapter('b', null),
    ]);
    expect([...numbers.entries()]).toEqual([
      ['a', 1],
      ['b', 2],
    ]);
  });
});

describe('chaptersAfterMove', () => {
  it('draws the moved chapter in its new act and place, numbered again from 1', () => {
    const chapters = [chapter('a', 'act1'), chapter('b', 'act1'), chapter('c', null)];
    const moved = chaptersAfterMove(chapters, {
      chapterCode: 'c',
      actId: 'act1',
      order: ['c', 'a', 'b'],
    });
    expect(moved.map((item) => [item.code, item.actId, item.position])).toEqual([
      ['c', 'act1', 1],
      ['a', 'act1', 2],
      ['b', 'act1', 3],
    ]);
  });

  it('leaves the chapters it was given untouched, so a failed save can put the board back', () => {
    const chapters = [chapter('a', 'act1'), chapter('b', null)];
    chaptersAfterMove(chapters, { chapterCode: 'b', actId: 'act1', order: ['b', 'a'] });
    expect(chapters[1]?.actId).toBeNull();
  });
});

describe('waitingMoveSummary', () => {
  it('says the moved chapter’s new number and which others change, for the note over the board', () => {
    const published = book.map((each) => ({ ...each, status: 'published' }));
    // b (chapter 2) goes to the end of Act II, after c: b becomes 3 and c becomes 2.
    const summary = waitingMoveSummary(published, {
      chapterCode: 'b',
      actId: 'two',
      order: ['a', 'c', 'b', 'd'],
    });
    expect(summary).toEqual({
      title: 'b',
      isPublished: true,
      fromNumber: 2,
      toNumber: 3,
      actId: 'two',
      isSameAct: false,
      othersFrom: [3],
      othersTo: [2],
    });
  });

  it('has nothing to say about a chapter without a number, such as a prologue', () => {
    const withPrologue = [chapter('p', 'one', 'prologue'), ...book];
    expect(
      waitingMoveSummary(withPrologue, {
        chapterCode: 'p',
        actId: 'two',
        order: ['a', 'p', 'b', 'c', 'd'],
      }),
    ).toBeNull();
  });
});
