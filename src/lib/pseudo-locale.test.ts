/**
 * Tests for the long-word pseudo-locale (NEWLOOK-QA; src/lib/pseudo-locale.ts).
 */
import { describe, expect, it } from 'vitest';

import {
  isPseudoLocaleRequested,
  lengthenForPseudoLocale,
  PSEUDO_LOCALE_STORAGE_KEY,
  pseudoLocalePostProcessor,
} from './pseudo-locale';

/** A stand-in for localStorage holding the given values. */
function storageWith(values: Record<string, string>): Pick<Storage, 'getItem'> {
  return { getItem: (key: string) => values[key] ?? null };
}

describe('the long-word pseudo-locale', () => {
  it('makes a sentence about 40% longer and keeps the original words', () => {
    const text = 'Continue reading where you stopped last time';
    const longer = lengthenForPseudoLocale(text);
    expect(longer).toContain(text);
    expect(longer.length).toBeGreaterThanOrEqual(Math.ceil(text.length * 1.4));
    expect(longer.length).toBeLessThanOrEqual(Math.ceil(text.length * 1.4) + 1);
  });

  it('ends every text with one long unbroken word inside square brackets', () => {
    const longer = lengthenForPseudoLocale('Save the chapter and go back to the story');
    expect(longer.startsWith('[')).toBe(true);
    expect(longer.endsWith(']')).toBe(true);
    const lastWord = longer.slice(0, -1).split(' ').pop() ?? '';
    expect(lastWord.length).toBeGreaterThanOrEqual(10);
  });

  it('pads a long text with words no longer than 18 letters, like a long real compound', () => {
    const text =
      'Download a copy of everything you wrote, every comment you posted and every list you made, as one file you can keep';
    const longer = lengthenForPseudoLocale(text);
    expect(longer.length).toBeGreaterThanOrEqual(Math.ceil(text.length * 1.4));
    const padding = longer.slice(text.length + 2, -1);
    for (const word of padding.split(' ')) expect(word.length).toBeLessThanOrEqual(18);
  });

  it('gives a one-word label at least two extra letters', () => {
    expect(lengthenForPseudoLocale('Save')).toBe('[Save șț]');
  });

  it('uses Romanian letters with comma below, never the cedilla forms', () => {
    const longer = lengthenForPseudoLocale('A long enough sentence to need a long word');
    expect(longer).toMatch(/[șț]/);
    expect(longer).not.toMatch(/[şţ]/);
  });

  it('leaves empty text, text without letters and addresses alone', () => {
    expect(lengthenForPseudoLocale('')).toBe('');
    expect(lengthenForPseudoLocale(' · ')).toBe(' · ');
    expect(lengthenForPseudoLocale('1,204')).toBe('1,204');
    expect(lengthenForPseudoLocale('/write/new')).toBe('/write/new');
    expect(lengthenForPseudoLocale('https://example.com/help')).toBe('https://example.com/help');
  });

  it('passes values that are not strings through the post-processor unchanged', () => {
    const list = ['one', 'two'];
    expect(pseudoLocalePostProcessor.process(list)).toBe(list);
    expect(pseudoLocalePostProcessor.process('Library')).toBe('[Library șț]');
  });

  it('is asked for by the localStorage flag or by ?pseudo=1, and by nothing else', () => {
    expect(isPseudoLocaleRequested(storageWith({ [PSEUDO_LOCALE_STORAGE_KEY]: 'on' }), '')).toBe(
      true,
    );
    expect(isPseudoLocaleRequested(storageWith({}), '?pseudo=1')).toBe(true);
    expect(isPseudoLocaleRequested(storageWith({}), '?pseudo=0')).toBe(false);
    expect(isPseudoLocaleRequested(storageWith({ [PSEUDO_LOCALE_STORAGE_KEY]: 'off' }), '')).toBe(
      false,
    );
  });
});
