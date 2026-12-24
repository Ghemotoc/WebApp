/**
 * Tests for classLines: the lines of the Classes page's own blocks (S1-E11-96).
 */
import { describe, expect, it } from 'vitest';

import { parsePointedChapters, parseStudents, pointsLeft } from './classLines';

describe('the lines of the Classes page', () => {
  it('reads the students and what they did', () => {
    expect(parseStudents('Wren Moss | Handed in\n | nobody\nTeo Vale')).toEqual([
      { name: 'Wren Moss', state: 'Handed in' },
      { name: 'Teo Vale', state: '' },
    ]);
  });

  it('reads the chapters, never with more than three points', () => {
    expect(parsePointedChapters('A polite ghost | Teo Vale | 1\nMidnight | Ink & Ivy | 9')).toEqual(
      [
        { title: 'A polite ghost', writer: 'Teo Vale', points: 1 },
        { title: 'Midnight', writer: 'Ink & Ivy', points: 3 },
      ],
    );
  });

  it('counts what is left of the ten points', () => {
    expect(pointsLeft([2, 1, 0])).toBe(7);
    expect(pointsLeft([])).toBe(10);
  });
});
