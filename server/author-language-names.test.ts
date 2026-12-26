/**
 * Unit tests for the table of language names behind "Traditional (Swedish)" (S1-E1-20).
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import { classicAuthorName } from '../src/lib/classicAuthorName';
import { rememberLanguageTexts } from '../src/lib/otherLanguageTexts';
import swedishAuthorNames from '../src/locales/sv/authorNames.json';
import { interfaceLanguages } from '../src/schemas/interfaceLanguages';
import { authorLanguageName } from './author-language-names';

/** Languages that stand after "Traditional" in the database, from each part of the table. */
const bracketLanguages = [
  ['Arabic', 'ar'],
  ['Welsh', 'cy'],
  ['German', 'de'],
  ['Polish', 'pl'],
  ['Romanian', 'ro'],
  ['Swedish', 'sv'],
  ['Chinese', 'zh'],
] as const;

describe('the language after an unknown author', () => {
  afterEach(() => {
    vi.restoreAllMocks();
  });

  it('is written in the language of the page', () => {
    expect(authorLanguageName('Swedish', 'sv')).toBe('svenska');
    expect(authorLanguageName('Polish', 'ro')).toBe('poloneză');
    expect(authorLanguageName('German', 'de')).toBe('Deutsch');
  });

  it.each(bracketLanguages)('calls %s what the browser calls it', (englishName, code) => {
    for (const language of interfaceLanguages) {
      const browser = new Intl.DisplayNames(language, { type: 'language' });
      expect(authorLanguageName(englishName, language)).toBe(browser.of(code));
    }
  });

  it('never starts the slow list of languages for the name of an author', () => {
    rememberLanguageTexts('sv', { authorNames: swedishAuthorNames });
    const slowList = vi.spyOn(Intl, 'DisplayNames');
    expect(classicAuthorName('Traditional (Swedish)', 'sv', authorLanguageName)).toBe(
      'Traditionell (svenska)',
    );
    expect(slowList).not.toHaveBeenCalled();
  });

  it('says nothing for brackets that hold no language', () => {
    expect(authorLanguageName('Pali Canon', 'sv')).toBeNull();
    expect(authorLanguageName('', 'sv')).toBeNull();
    expect(authorLanguageName('Swedish', 'xx')).toBeNull();
  });
});
