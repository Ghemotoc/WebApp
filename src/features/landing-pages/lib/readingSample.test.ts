/**
 * Tests for readingSample: the lines of the Read page's classics (S1-E11-94).
 */
import { describe, expect, it } from 'vitest';

import { firstOpeningOf, parseClassicOpenings } from './readingSample';

describe('the first words of the classics', () => {
  const openings = parseClassicOpenings(
    'en | English | Marley was dead. | A Christmas Carol\nfr | Français | Pendant la guerre. | De la Terre à la Lune | open\nbroken',
  );

  it('reads each language and leaves a broken line out', () => {
    expect(openings).toEqual([
      {
        code: 'en',
        name: 'English',
        words: 'Marley was dead.',
        book: 'A Christmas Carol',
        isOpen: false,
      },
      {
        code: 'fr',
        name: 'Français',
        words: 'Pendant la guerre.',
        book: 'De la Terre à la Lune',
        isOpen: true,
      },
    ]);
  });

  it('opens on the marked one, or on the first when none is marked', () => {
    expect(firstOpeningOf(openings)).toBe(1);
    expect(firstOpeningOf(openings.slice(0, 1))).toBe(0);
  });
});
