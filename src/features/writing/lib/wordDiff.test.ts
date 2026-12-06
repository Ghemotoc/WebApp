/**
 * Tests for wordDiff (NEWLOOK-7b, board D20): History's word-by-word comparison.
 */
import { describe, expect, it } from 'vitest';

import { paragraphsOf, wordDiff } from './wordDiff';

describe('wordDiff', () => {
  it('marks a changed word as removed and its replacement as added', () => {
    const result = wordDiff(
      'The lift stopped with a small sigh.',
      'The lift stopped with a small apology of a sound.',
    );
    expect(result.paragraphs).toEqual([
      [
        { kind: 'same', text: 'The lift stopped with a small ' },
        { kind: 'removed', text: 'sigh.' },
        { kind: 'added', text: 'apology of a sound.' },
      ],
    ]);
    expect(result.removedWords).toBe(1);
    expect(result.addedWords).toBe(4);
  });

  it('keeps an unchanged paragraph whole and counts nothing for it', () => {
    const result = wordDiff('One.\n\nTwo words.', 'One.\n\nTwo words.');
    expect(result.paragraphs).toEqual([
      [{ kind: 'same', text: 'One.' }],
      [{ kind: 'same', text: 'Two words.' }],
    ]);
    expect(result.addedWords).toBe(0);
    expect(result.removedWords).toBe(0);
  });

  it('shows a new paragraph as added and a dropped one as removed', () => {
    const added = wordDiff('Start.', 'Start.\n\nA new ending here.');
    expect(added.paragraphs[1]).toEqual([{ kind: 'added', text: 'A new ending here.' }]);
    expect(added.addedWords).toBe(4);
    const removed = wordDiff('Start.\n\nOld line.', 'Start.');
    expect(removed.paragraphs[1]).toEqual([{ kind: 'removed', text: 'Old line.' }]);
    expect(removed.removedWords).toBe(2);
  });

  it('pairs a reworded paragraph with the one it replaced, between unchanged ones', () => {
    const result = wordDiff(
      'A.\n\nThe radio played an old song.\n\nZ.',
      'A.\n\nThe radio played the song.\n\nZ.',
    );
    expect(result.paragraphs).toHaveLength(3);
    expect(result.paragraphs[1]).toEqual([
      { kind: 'same', text: 'The radio played ' },
      { kind: 'removed', text: 'an old ' },
      { kind: 'added', text: 'the ' },
      { kind: 'same', text: 'song.' },
    ]);
  });

  it('treats an empty earlier version as all added', () => {
    const result = wordDiff('', 'Fresh words.');
    expect(result.paragraphs).toEqual([[{ kind: 'added', text: 'Fresh words.' }]]);
    expect(result.addedWords).toBe(2);
  });
});

describe('paragraphsOf', () => {
  it('splits at blank lines and leaves out empty paragraphs', () => {
    expect(paragraphsOf('One\n\n\n  \nTwo\nstill two')).toEqual(['One', 'Two\nstill two']);
  });
});
