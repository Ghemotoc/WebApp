/**
 * Tests for the words of a page's first HTML in the languages besides English and Romanian (story
 * S1-E18-02): no finished translation is left out, a language's own words are used as soon as they
 * are there, and English stands in for the rest. A made-up set of Swedish texts stands in for a new
 * language. Who runs it: `npm test`.
 */
import { existsSync, readdirSync } from 'node:fs';
import { join } from 'node:path';
import { afterEach, describe, expect, it } from 'vitest';

import { rememberLanguageTexts } from '../src/lib/otherLanguageTexts';
import { searchTitleExtras } from '../src/lib/searchTitleWords';
import englishDiscovery from '../src/locales/en/discovery.json';
import englishForums from '../src/locales/en/forums.json';
import romanianForums from '../src/locales/ro/forums.json';
import { appPageHead } from './app-page-head';
import { helpCentreWordsFor } from './help-home-head';
import { pageTextsByLanguage, pageTextsIn } from './page-texts';

/** Where the text files are, one folder a language. */
const localesFolder = join(import.meta.dirname, '..', 'src', 'locales');

// The made-up words go away after each test, and the real ones come back (S1-E18-05).
afterEach(() => {
  rememberLanguageTexts('sv', pageTextsByLanguage.sv ?? {});
});

describe('the search words of a new language', () => {
  it('has a line in pageTextsByLanguage for every language whose text files are written', () => {
    const written = readdirSync(localesFolder).filter(
      (code) =>
        code !== 'en' && code !== 'ro' && existsSync(join(localesFolder, code, 'discovery.json')),
    );
    expect(Object.keys(pageTextsByLanguage).sort()).toEqual(written.sort());
  });

  it('reads the language’s own words, and English for one it lacks', () => {
    rememberLanguageTexts('sv', { discovery: { discover: { title: 'Läs' } } });
    const head = appPageHead('discover', 'sv');
    expect(head.title).toBe('Läs');
    expect(head.description).toBe(englishDiscovery.discover.introNoClassics);
    expect(head.language).toBe('sv');
  });

  it('reads English, never Romanian, while nothing is written', () => {
    // Swedish without its texts plays the language that has none; afterEach puts them back.
    rememberLanguageTexts('sv', {});
    const forums = { en: englishForums, ro: romanianForums };
    expect(pageTextsIn('sv', 'forums', forums).title).toBe(englishForums.title);
    expect(pageTextsIn('ro', 'forums', forums).title).toBe(romanianForums.title);
    expect(helpCentreWordsFor('sv').code).toBe('en');
    expect(searchTitleExtras('legal', 'sv')).toEqual(searchTitleExtras('legal', 'en'));
  });
});
