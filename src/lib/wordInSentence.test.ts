/**
 * Tests for words inside a sentence (story S1-E18-05): small in most languages, with their capital in
 * German. Who runs it: `npm test`.
 */
import { describe, expect, it } from 'vitest';

import { headingInSentence, wordsInSentence } from './wordInSentence';

describe('words inside a sentence', () => {
  it('are small in English, Romanian and Swedish', () => {
    expect(wordsInSentence('Young Adult', 'en')).toBe('young adult');
    expect(wordsInSentence('Școală', 'ro')).toBe('școală');
    expect(headingInSentence('Kapitel 4 · Anna', 'sv')).toBe('kapitel 4 · Anna');
  });

  it('keep their capital in German, where every noun has one', () => {
    expect(wordsInSentence('Liebesromane', 'de')).toBe('Liebesromane');
    expect(headingInSentence('Kapitel 4', 'de-AT')).toBe('Kapitel 4');
  });
});
