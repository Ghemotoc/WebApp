/**
 * Tests for the small word decisions on a classic writer's page (story S1-E5-17): the years, the
 * languages and which language a text shows in.
 */
import { describe, expect, it } from 'vitest';

import { biographyLanguages } from '@/lib/classicAuthorTexts';

import { authorPagePath } from './authorAddress';
import { authorTextFor, authorYears, writtenInNames } from './authorWords';

/** Writes a year before Christ as the English page does. */
const beforeChrist = (year: number) => `${year} BC`;

describe('authorYears', () => {
  it('gives both years, one year, or nothing when neither is known', () => {
    expect(authorYears({ birthYear: 1839, diedYear: 1889 }, beforeChrist)).toEqual({
      label: 'lived',
      text: '1839–1889',
    });
    expect(authorYears({ birthYear: 1839, diedYear: null }, beforeChrist)?.label).toBe('born');
    expect(authorYears({ birthYear: null, diedYear: 1889 }, beforeChrist)?.label).toBe('died');
    expect(authorYears({ birthYear: null, diedYear: null }, beforeChrist)).toBeNull();
  });

  it('writes a year before Christ in words', () => {
    expect(authorYears({ birthYear: -70, diedYear: -19 }, beforeChrist)?.text).toBe('70 BC–19 BC');
  });
});

describe('writtenInNames', () => {
  it('names three languages at most and starts with a capital', () => {
    expect(writtenInNames(['ro', 'fr', 'de', 'it'], 'en')).toBe('Romanian, French and German');
    expect(writtenInNames(['fr'], 'ro')).toBe('Franceză');
  });
});

describe('the language of the texts', () => {
  const texts = {
    en: { lede: 'Poet', bio: 'A life.' },
    fr: { bio: 'Une vie.' },
    ro: { lede: 'Poet' },
  };

  it('puts the page’s language first, then English, then the others', () => {
    expect(biographyLanguages(texts, 'fr')).toEqual(['fr', 'en']);
    // Romanian has a line but no life, so it gets no button.
    expect(biographyLanguages(texts, 'ro')).toEqual(['en', 'fr']);
    expect(biographyLanguages({}, 'en')).toEqual([]);
  });

  it('falls back to English and says which language the text is in', () => {
    expect(authorTextFor(texts, 'bio', 'sv')).toEqual({ text: 'A life.', language: 'en' });
    expect(authorTextFor(texts, 'hook', 'sv')).toBeNull();
  });
});

describe('authorPagePath', () => {
  it('builds the address', () => {
    expect(authorPagePath('ion-creanga')).toBe('/authors/ion-creanga');
  });
});
