/**
 * Tests for povLanes.ts: the lanes' columns, with the Narrator last (bundle G10 ATLAS, part c2),
 * and board E30's shares, act headings and longest run (NEWLOOK-8b).
 */
import { describe, expect, it } from 'vitest';

import type { StorylineChapter } from '../api/storyline';

import { narratorValue } from './pointOfView';
import { actRuns, isToldBy, laneTellers, longestVoiceRun, tellerShares } from './povLanes';

/** A chapter told by a character, by the Narrator or by nobody. */
function chapter(code: string, teller: string | null): StorylineChapter {
  return {
    code,
    position: 0,
    title: code,
    status: 'draft',
    kind: 'chapter',
    planningStatus: 'idea',
    povCharacterId: teller === narratorValue ? null : teller,
    povIsNarrator: teller === narratorValue,
    actId: null,
    wordCount: 0,
    wordTarget: null,
    worldDate: '',
    worldSort: null,
  };
}

const cast = [
  { id: 'ana', name: 'Ana' },
  { id: 'bogdan', name: 'Bogdan' },
  { id: 'calin', name: 'Călin' },
];

describe('the point-of-view lanes', () => {
  it('there is a column for each character who tells a chapter, in the cast’s order', () => {
    const tellers = laneTellers(cast, [chapter('one', 'bogdan'), chapter('two', 'ana')]);
    expect(tellers).toEqual([
      { id: 'ana', name: 'Ana' },
      { id: 'bogdan', name: 'Bogdan' },
    ]);
  });

  it('the Narrator gets the last column once they tell a chapter', () => {
    const tellers = laneTellers(cast, [chapter('one', narratorValue), chapter('two', 'ana')]);
    expect(tellers).toEqual([
      { id: 'ana', name: 'Ana' },
      { id: narratorValue, name: null },
    ]);
  });

  it('a story told only by the Narrator still has lanes', () => {
    expect(laneTellers(cast, [chapter('one', narratorValue)])).toEqual([
      { id: narratorValue, name: null },
    ]);
  });

  it('a chapter’s mark goes in its teller’s column only', () => {
    expect(isToldBy(chapter('one', 'ana'), 'ana')).toBe(true);
    expect(isToldBy(chapter('one', 'ana'), narratorValue)).toBe(false);
    expect(isToldBy(chapter('one', narratorValue), narratorValue)).toBe(true);
    expect(isToldBy(chapter('one', null), 'ana')).toBe(false);
  });
});

describe('the new look of the lanes (board E30)', () => {
  it('a voice’s share counts its chapters, adds up their words and measures it against the book', () => {
    const book = [
      { ...chapter('a', 'mara'), wordCount: 1000 },
      { ...chapter('b', 'mara'), wordCount: 500 },
      chapter('c', 'teo'),
      chapter('d', null),
    ];
    const [mara, teo] = tellerShares(
      [
        { id: 'mara', name: 'Mara' },
        { id: 'teo', name: 'Teo' },
      ],
      book,
    );
    expect(mara).toMatchObject({ chapterCount: 2, wordCount: 1500, percent: 50 });
    expect(teo).toMatchObject({ chapterCount: 1, wordCount: 0, percent: 25 });
  });

  it('an act gets one heading per run of its chapters side by side', () => {
    const acts = ['one', 'one', 'two', null, 'two'].map((actId) => ({ actId }));
    expect(actRuns(acts)).toEqual([
      { actId: 'one', length: 2 },
      { actId: 'two', length: 1 },
      { actId: null, length: 1 },
      { actId: 'two', length: 1 },
    ]);
  });

  it('the longest run in one voice is the later of two runs as long, and nobody’s run never counts', () => {
    const book = ['mara', 'mara', 'teo', null, null, null, 'mara', 'mara'].map((teller, index) =>
      chapter(String(index), teller),
    );
    expect(longestVoiceRun(book)).toEqual({ tellerId: 'mara', firstIndex: 6, lastIndex: 7 });
  });

  it('no voice telling two chapters in a row gives no run', () => {
    expect(longestVoiceRun([chapter('a', 'mara'), chapter('b', 'teo')])).toBeNull();
    expect(longestVoiceRun([])).toBeNull();
  });
});
