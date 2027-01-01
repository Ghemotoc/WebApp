/** Tests for "Find a language" (S1-E3-28): typing leaves only the languages that match. */
import { describe, expect, it } from 'vitest';

import { findLanguages } from './findLanguages';

/** A few languages as a Romanian page lists them. */
const languages = [
  { slug: 'norwegian', code: 'nb', label: 'Norvegiană', letters: [] },
  { slug: 'swedish', code: 'sv', label: 'Suedeză', letters: [] },
  { slug: 'northern-sami', code: 'se', label: 'Sami de nord', letters: [] },
  { slug: 'not-known', code: null, label: null, letters: [] },
];

/** The address names of what is left after typing. */
const found = (typed: string) => findLanguages(languages, typed).map(({ slug }) => slug);

describe('finding a language', () => {
  it('shows every language until somebody types', () => {
    expect(found('  ')).toHaveLength(4);
  });

  it('leaves only the matches, with or without accents and capitals', () => {
    expect(found('SUEDEZA')).toEqual(['swedish']);
  });

  it('finds the start of any word, not letters in the middle', () => {
    expect(found('nord')).toEqual(['northern-sami']);
    expect(found('edeza')).toEqual([]);
  });

  it('finds a language by its own name too', () => {
    expect(found('svenska')).toEqual(['swedish']);
  });
});
