/**
 * Tests for splitHeadingLines (SPLIT-HEADINGS; Robert, 14 Dec 2026, canvas Version 107).
 */
import { describe, expect, it } from 'vitest';
import { splitHeadingLines } from './splitHeadingLines';

describe('splitHeadingLines', () => {
  it('keeps a heading of three words or fewer on one line', () => {
    expect(splitHeadingLines('Before you start')).toEqual(['Before you start']);
    expect(splitHeadingLines('Questions')).toEqual(['Questions']);
  });

  it('breaks four words into two lines of two', () => {
    expect(splitHeadingLines('Before you join in')).toEqual(['Before you', 'join in']);
  });

  it('breaks five words as the canvas draws them, two then three', () => {
    expect(splitHeadingLines('Before you write to us')).toEqual(['Before you', 'write to us']);
  });

  it('never puts more than three words on a line', () => {
    const lines = splitHeadingLines('one two three four five six seven eight nine ten');
    expect(lines).toEqual(['one two', 'three four', 'five six seven', 'eight nine ten']);
    for (const line of lines) expect(line.split(' ').length).toBeLessThanOrEqual(3);
  });

  it('balances seven words as two, two and three', () => {
    expect(splitHeadingLines('a b c d e f g')).toEqual(['a b', 'c d', 'e f g']);
  });

  it('treats extra spaces and line breaks as one space, and an empty heading as no lines', () => {
    expect(splitHeadingLines('  Start a\n class   space ')).toEqual(['Start a', 'class space']);
    expect(splitHeadingLines('   ')).toEqual([]);
  });
});
