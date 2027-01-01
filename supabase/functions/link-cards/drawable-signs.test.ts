/**
 * Tests for the signs of a link picture (drawable-signs.ts; S1-E5-56).
 */
import { describe, expect, it } from 'vitest';

import { drawableSigns, fontsHold } from './drawable-signs.ts';

describe('the signs of a link picture', () => {
  it('takes the invisible joiner out from between a full stop and a dash', () => {
    expect(drawableSigns('1801.\u2060—I have just returned')).toBe('1801.—I have just returned');
  });

  it('writes a sign the fonts lack with one that reads the same', () => {
    expect(drawableSigns('well\u2011known')).toBe('well-known');
    expect(drawableSigns('Mr. \u2E3A')).toBe('Mr. ——');
    expect(drawableSigns('\u2015 Yes?')).toBe('— Yes?');
    expect(drawableSigns('10\u202F000')).toBe('10 000');
    expect(drawableSigns('the \uFB01rst o\uFB03ce')).toBe('the first office');
  });

  it('joins an accent with its letter and keeps the letters of every language', () => {
    expect(drawableSigns('S\u0326tefan')).toBe('Ștefan');
    const words = 'Țară, Ærø, l’été, Straße, ¿Qué?, Ελλάδα, Москва\n„Da“ – «no»';
    expect(drawableSigns(words)).toBe(words);
    expect(fontsHold(words)).toBe(true);
  });

  it('leaves a card’s details readable as JSON', () => {
    const details = { title: 'One \u2060"two"', opening: 'A\u2060  \nB' };
    expect(JSON.parse(drawableSigns(JSON.stringify(details)))).toEqual({ title: 'One "two"', opening: 'A  \nB' });
  });

  it('knows a sign the fonts can’t draw', () => {
    expect(fontsHold('A \u2192 B')).toBe(false);
    expect(fontsHold('港口')).toBe(false);
  });
});
