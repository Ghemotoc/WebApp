/**
 * Tests that a story page says a fact once, in every interface language (S1-E5-44): plays are named
 * once in "More like this", and a classic's own page doesn't point at itself for its source and
 * license.
 *
 * Who runs it: `npm test`. What it calls: listFormWords.ts and story-statement.ts, with the real
 * locale files.
 */
import { describe, expect, it } from 'vitest';

import { appPageLanguages } from './appPageLanguages';
import { listPageWordsIn, savedSearchHeading, savedSearchName } from './listFormWords';
import { rememberLanguageTexts } from './otherLanguageTexts';
import { statementClosingLine, type StoryStatementWords } from './story-statement';

/** The parts of the locale files these tests read. */
interface LocaleFile {
  storyFooter: StoryStatementWords;
  categories: Record<string, string>;
}

/** The locale files the two lines are written from, by path. */
const files = import.meta.glob<LocaleFile>('../locales/*/{reading,searchPages,writing}.json', {
  eager: true,
  import: 'default',
});

/** One language's file; a missing one fails the test that asks for it. */
function fileOf(language: string, namespace: string): LocaleFile {
  const file = files[`../locales/${language}/${namespace}.json`];
  if (file === undefined) throw new Error(`No ${namespace}.json for ${language}`);
  return file;
}

// The list words of the languages besides English and Romanian are remembered, as in the browser.
for (const language of appPageLanguages) {
  if (language !== 'en' && language !== 'ro') {
    rememberLanguageTexts(language, { searchPages: fileOf(language, 'searchPages') });
  }
}

/** The words that say "license" in the ten languages. */
const licenseWord = /licen|lisens|licens|lizenz/i;

describe.each(appPageLanguages)('a story page in %s', (language) => {
  it('names plays once, though they are a form and a genre', () => {
    // The form's own name stands in for the genre's: both say "Plays".
    const plays = fileOf(language, 'writing').categories.plays ?? '';
    const labels = {
      categoryName: plays,
      genreSlug: 'plays',
      genreName: plays,
      moodName: null,
      form: 'drama' as const,
    };
    expect(savedSearchHeading(labels)).toBe(plays);
    // The form's words alone: no colon and no second name.
    const words = listPageWordsIn(language).formWordsShort.drama;
    expect(savedSearchName(labels, language).toLowerCase()).toBe(words.toLowerCase());
  });

  it('closes a classic’s own page without pointing at the source and license again', () => {
    const words = fileOf(language, 'reading').storyFooter;
    // Full stops in a title must not cut the line short.
    const facts = {
      title: 'Dr. Jekyll. A Case',
      categorySlug: 'fiction',
      genre: null,
      writerName: 'R. L. Stevenson',
      languageCode: language,
      isMature: false,
    };
    const inReader = { isClassic: true, chapterName: '1', isStoryPage: false };
    const onPage = { isClassic: true, chapterName: null, isStoryPage: true };
    const whole = statementClosingLine(words, facts, inReader, 'Brand');
    const short = statementClosingLine(words, facts, onPage, 'Brand');
    // What goes is the last sentence; the rest stays word for word.
    expect(short).toContain('Dr. Jekyll. A Case');
    expect(whole.startsWith(`${short} `)).toBe(true);
    expect(whole.slice(short.length)).toMatch(licenseWord);
    expect(short).not.toMatch(licenseWord);
  });
});
