/**
 * Tests for talkLines: the lines of the Together page's own blocks (S1-E11-95).
 */
import { describe, expect, it } from 'vitest';

import { firstTalkedLineOf, parseListLink, parseListRows, parseTalkLines } from './talkLines';

describe('a story line and its comments', () => {
  const lines = parseTalkLines(
    'lost | before any line\n# Mara counted.\nbookfox | Nice touch.\n> inkwolf | Thank you.\n# One more. | open\nno bar',
  );

  it('puts each comment under its line and knows the writer', () => {
    expect(lines).toEqual([
      {
        words: 'Mara counted.',
        isOpen: false,
        comments: [
          { name: 'bookfox', words: 'Nice touch.', isWriter: false },
          { name: 'inkwolf', words: 'Thank you.', isWriter: true },
        ],
      },
      { words: 'One more.', isOpen: true, comments: [] },
    ]);
  });

  it('opens on the marked line, or on the first when none is marked', () => {
    expect(firstTalkedLineOf(lines)).toBe(1);
    expect(firstTalkedLineOf(lines.slice(0, 1))).toBe(0);
  });
});

describe('a list and its link', () => {
  it('reads the rows', () => {
    expect(parseListRows('One story | Its readers\n | nothing\nOne genre')).toEqual([
      { title: 'One story', words: 'Its readers' },
      { title: 'One genre', words: '' },
    ]);
  });

  it('never leads to another site', () => {
    expect(parseListLink('See the forums | /forums')?.address).toBe('/forums');
    expect(parseListLink('See the forums | https://example.com')).toBeUndefined();
    expect(parseListLink('See the forums | //example.com')).toBeUndefined();
  });
});
