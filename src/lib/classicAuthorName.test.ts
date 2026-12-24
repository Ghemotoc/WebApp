/**
 * Tests for the words that stand in for a classic's unknown author (story S1-E18-29).
 *
 * What it runs: classicAuthorName() and writerNameOnPage() with the real words of each language.
 */
import { afterEach, describe, expect, it } from 'vitest';

import { classicAuthorName, writerNameOnPage } from './classicAuthorName';
import './first-text/romanianFirstText';
import { rememberLanguageTexts } from './otherLanguageTexts';

/** Every language's words, read from the files themselves. */
const files = import.meta.glob<Record<string, string>>('../locales/*/authorNames.json', {
  eager: true,
  import: 'default',
});
const wordsByLanguage = Object.fromEntries(
  Object.entries(files).map(([path, words]) => [path.split('/')[2] ?? '', words]),
);
const translated = Object.entries(wordsByLanguage).filter(([language]) => language !== 'en');

// As the app does when a language's download arrives; Romanian comes with its first text above.
for (const [language, words] of translated) {
  if (language !== 'ro') rememberLanguageTexts(language, { authorNames: words });
}

afterEach(() => {
  document.documentElement.lang = '';
});

describe('the author of a classic', () => {
  it('reads "Hindu scripture" in Swedish on a Swedish page', () => {
    document.documentElement.lang = 'sv';
    expect(classicAuthorName('Hindu scripture')).toBe('Hinduisk helig skrift');
  });

  it('gives the language in brackets its name in the reader’s language', () => {
    expect(classicAuthorName('Traditional (Swedish)', 'sv')).toBe('Traditionell (svenska)');
    expect(classicAuthorName('Traditional (Polish)', 'ro')).toBe('Folclor (poloneză)');
  });

  it('leaves out brackets that hold an English note', () => {
    expect(classicAuthorName('Buddhist scripture (Pali Canon)', 'sv')).toBe(
      'Buddhistisk helig skrift',
    );
  });

  it('has nothing to change in English', () => {
    expect(classicAuthorName('Traditional (Swedish)', 'en')).toBe('Traditional (Swedish)');
  });

  it('never changes a real name', () => {
    for (const name of ['Selma Lagerlöf', 'Mihai Eminescu', 'constructor', 'Homer (attributed)']) {
      expect(classicAuthorName(name, 'sv')).toBe(name);
    }
  });

  it.each(translated)('has every description in %s', (language, words) => {
    const english = wordsByLanguage.en ?? {};
    expect(Object.keys(words).sort()).toEqual(Object.keys(english).sort());
    for (const [key, description] of Object.entries(english)) {
      expect(classicAuthorName(description, language)).toBe(words[key]);
    }
  });

  it('leaves a member who calls themselves Anonymous alone', () => {
    document.documentElement.lang = 'sv';
    expect(writerNameOnPage({ display_name: 'Anonymous', classic_author: null })).toBe('Anonymous');
    expect(writerNameOnPage({ display_name: 'Anonymous' })).toBe('Anonymous');
    expect(writerNameOnPage({ display_name: 'Anonymous', classic_author: {} })).toBe('Anonym');
  });
});
