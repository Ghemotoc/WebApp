/**
 * Unit tests for whole numbers written without Intl (S1-E1-20, Cloudflare error 1102).
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import { fillClassicsCount } from '../features/landing-pages/lib/classicsCount';
import { wholeNumberWords } from './whole-number';

/** Every language of the site, with the English the site writes numbers in. */
const siteLanguages = ['en', 'ro', 'sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt'];

/** Numbers at each edge: before and after a separator appears, and with two separators. */
const numbers = [0, 7, 19, 100, 999, 1000, 4475, 9999, 10_000, 23_463, 999_999, 1_234_567];

describe('a whole number in words', () => {
  afterEach(() => {
    vi.restoreAllMocks();
  });

  it.each(siteLanguages)('reads in %s exactly as the browser would write it', (language) => {
    const browser = new Intl.NumberFormat(language === 'en' ? 'en-GB' : language);
    for (const number of numbers) {
      expect(wholeNumberWords(number, language)).toBe(browser.format(number));
    }
  });

  it('is written the English way in a language the site has no rule for', () => {
    expect(wholeNumberWords(4475, 'xx')).toBe('4,475');
  });

  it('never starts the slow number formatter for the classics count on the home page', () => {
    const slowFormatter = vi.spyOn(Intl, 'NumberFormat');
    for (const language of siteLanguages) {
      fillClassicsCount('{{classicsCount}} classics', 23_463, language);
    }
    expect(slowFormatter).not.toHaveBeenCalled();
  });
});
