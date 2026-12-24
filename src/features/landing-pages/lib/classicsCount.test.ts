/**
 * Unit tests for the {{classicsCount}} token (LANDING-FIX-1a).
 */
import { describe, expect, it } from 'vitest';

import { classicsCountWords, fillClassicsCount } from './classicsCount';

describe('the classics count in copy', () => {
  it('writes the number with an English comma', () => {
    expect(fillClassicsCount('New stories and {{classicsCount}} classics', 4475, 'en')).toBe(
      'New stories and 4,475 classics',
    );
  });

  it('writes the Romanian number with a dot and the "de" the grammar needs', () => {
    expect(fillClassicsCount('Povești noi și {{classicsCount}} clasici', 4475, 'ro')).toBe(
      'Povești noi și 4.475 de clasici',
    );
    expect(classicsCountWords(19, 'ro')).toBe('19');
    expect(classicsCountWords(101, 'ro')).toBe('101');
    expect(classicsCountWords(100, 'ro')).toBe('100 de');
  });

  it('says "thousands of" while the number is unknown, with a capital at a sentence start', () => {
    expect(fillClassicsCount('{{classicsCount}} classics, complete.', null, 'en')).toBe(
      'Thousands of classics, complete.',
    );
    expect(fillClassicsCount('Yes. {{classicsCount}} clasici.', 0, 'ro')).toBe(
      'Yes. Mii de clasici.',
    );
  });

  it('writes the number and the words the way Swedish and German do (S1-E18-05)', () => {
    expect(classicsCountWords(4475, 'sv').replace(/\s/g, ' ')).toBe('4 475');
    expect(classicsCountWords(4475, 'de')).toBe('4.475');
    expect(fillClassicsCount('{{classicsCount}} klassiker.', null, 'sv')).toBe(
      'Tusentals klassiker.',
    );
  });

  it('leaves text without the token alone', () => {
    expect(fillClassicsCount('No token here', 4475, 'en')).toBe('No token here');
  });
});
