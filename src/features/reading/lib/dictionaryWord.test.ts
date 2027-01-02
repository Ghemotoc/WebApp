/**
 * Tests for which choices show a word's meaning (story S1-E4-18a).
 */
import { describe, expect, it } from 'vitest';

import { dictionaryWordOf } from './dictionaryWord';

describe('which choices show a meaning', () => {
  it('one word in an English story, without the punctuation around it', () => {
    expect(dictionaryWordOf('“lighthouse,” ', 'en')).toBe('lighthouse');
    expect(dictionaryWordOf('don’t.', 'eng')).toBe('don’t');
    expect(dictionaryWordOf('well-known', 'en-GB')).toBe('well-known');
  });

  it('not two words, a number or another language', () => {
    expect(dictionaryWordOf('the lamp', 'en')).toBeNull();
    expect(dictionaryWordOf('1984', 'en')).toBeNull();
    expect(dictionaryWordOf('lampă', 'ro')).toBeNull();
    expect(dictionaryWordOf('lamp', null)).toBeNull();
    expect(dictionaryWordOf('lamp', 'enm')).toBeNull();
  });
});
