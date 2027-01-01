/**
 * Tests for text-direction.ts: which languages run right to left, and the attributes an element
 * in a language gets (bundle RTL-1).
 */
import { describe, expect, it } from 'vitest';

import { createI18n } from './i18n';
import {
  keptApart,
  languageAttributes,
  textDirectionFromLetters,
  textDirectionOf,
} from './text-direction';

describe('textDirectionOf', () => {
  it('Hebrew, Yiddish, Arabic, Farsi and Dari run right to left', () => {
    for (const tag of ['he', 'yi', 'ar', 'fa', 'prs', 'fa-AF']) {
      expect(textDirectionOf(tag)).toBe('rtl');
    }
  });

  it('Romanian, English and Venetian run left to right', () => {
    for (const tag of ['ro', 'en', 'en-GB', 'vec']) {
      expect(textDirectionOf(tag)).toBe('ltr');
    }
  });

  it('a named script decides: Kurdish in Arabic letters turns, Uyghur in Latin letters does not', () => {
    expect(textDirectionOf('ku-Arab')).toBe('rtl');
    expect(textDirectionOf('ug-Latn')).toBe('ltr');
  });

  it('an unknown or missing language reads left to right', () => {
    expect(textDirectionOf(null)).toBe('ltr');
    expect(textDirectionOf(undefined)).toBe('ltr');
    expect(textDirectionOf('')).toBe('ltr');
  });

  it('case does not matter, as in BCP 47', () => {
    expect(textDirectionOf('HE')).toBe('rtl');
  });
});

describe('languageAttributes', () => {
  it('a Hebrew story gets lang and dir="rtl"', () => {
    expect(languageAttributes('he')).toEqual({ lang: 'he', dir: 'rtl' });
  });

  it('a Romanian story keeps only its lang, so nothing changes for it', () => {
    expect(languageAttributes('ro')).toEqual({ lang: 'ro', dir: undefined });
  });

  it('no language sets neither', () => {
    expect(languageAttributes(null)).toEqual({ lang: undefined, dir: undefined });
  });
});

describe('words without a language', () => {
  it.each([
    ['שלום לכולם.', 'rtl'],
    ['“قرأت الفصل الأول', 'rtl'],
    ['12. שלום', 'rtl'],
    ['Hello שלום', 'ltr'],
    ['春眠不覚暁', 'ltr'],
    ['', 'ltr'],
  ])('the first letter of %s decides its direction', (text, direction) => {
    expect(textDirectionFromLetters(text)).toBe(direction);
  });

  it('a name in Arabic is kept apart in a sentence and a Latin name stays as it was', () => {
    expect(keptApart('ليلى')).toBe('\u2068ليلى\u2069');
    expect(keptApart('Ana & Co')).toBe('Ana & Co');
    // The translations use it for every word they are filled in with.
    const { interpolation } = createI18n('en').options;
    expect(interpolation?.escape).toBe(keptApart);
  });
});
