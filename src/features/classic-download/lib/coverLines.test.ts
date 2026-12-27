/** Tests for the lines on a downloaded book's cover (story S1-E5-31). */
import { describe, expect, it } from 'vitest';

import { fitCoverLines } from './coverLines';

/** A made-up font in which every letter is half as wide as it is tall. */
const measure = (text: string, size: number) => Array.from(text).length * size * 0.5;
const room = { size: 100, width: 600, height: 500, lineHeight: 1.25 };

describe('fitCoverLines', () => {
  it('keeps a short title at the first size on one line', () => {
    expect(fitCoverLines('The Raven', room, measure)).toEqual({ size: 100, lines: ['The Raven'] });
  });

  it('breaks a title between words and never inside one', () => {
    const { lines } = fitCoverLines('The Count of Monte Cristo', room, measure);
    expect(lines).toEqual(['The Count of', 'Monte Cristo']);
  });

  it('shrinks a title whose longest word is wider than the label', () => {
    const { size, lines } = fitCoverLines('Uppfinningsrikedom', room, measure);
    expect(lines).toEqual(['Uppfinningsrikedom']);
    expect(measure(lines[0] ?? '', size)).toBeLessThanOrEqual(room.width);
  });

  it('shows every word of a very long title inside the height', () => {
    const title = Array.from({ length: 60 }, (_, index) => `word${String(index)}`).join(' ');
    const { size, lines } = fitCoverLines(title, room, measure);
    expect(lines.join(' ')).toBe(title);
    expect(lines.length * size * room.lineHeight).toBeLessThanOrEqual(room.height);
  });

  it('breaks a Japanese title after a character, because it has no spaces', () => {
    const { lines } = fitCoverLines('吾輩は猫である名前はまだ無い', room, measure);
    expect(lines.length).toBe(2);
    expect(lines.join('')).toBe('吾輩は猫である名前はまだ無い');
  });
});
