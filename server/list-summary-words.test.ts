/**
 * Tests for the sentence under a list page in Google (S1-E18-53): no word twice, a capital at the
 * start of a sentence and newest titles in the page's language, in all ten languages.
 *
 * Who runs it: `npm test`. What it calls: list-summary-words.ts, and list-page-head.ts with the real
 * locale files.
 */
import { describe, expect, it } from 'vitest';

import { appPageLanguages } from '../src/lib/appPageLanguages';
import { listPageWordsIn, savedSearchName, type ListPageForm } from '../src/lib/listFormWords';
import { listPageDescription, type ListPageHead } from './list-page-head';
import { titlesInLanguage, withFormWords, wordsNotYetSaid } from './list-summary-words';

/** A saved search for short stories, as the database describes it. */
const shortStories: ListPageHead = {
  kind: 'saved',
  key: 'fiction/short_stories',
  name: 'Fiction · Short stories',
  searchName: 'Short stories',
  language: 'en',
  form: 'fiction',
  storyCount: 2,
  line: null,
  isListed: true,
  stories: [
    { title: 'Шинель', slug: 'shinel', languageCode: 'ru' },
    { title: 'The Gift', slug: 'the-gift', languageCode: 'en' },
  ],
};

describe('a word that already starts the line', () => {
  it('is left out of the second half', () => {
    expect(listPageDescription({ ...shortStories, stories: [] }, 'Brand')).toBe(
      'Short stories to read free online on Brand: novellas, novels and books, one chapter at a time.',
    );
  });

  it('is left out on a poetry page whose name is one of the words', () => {
    const poetry = { name: 'Poetry', language: 'en', and: 'and' };
    expect(wordsNotYetSaid('poems, verse, poetry and poetry collections', poetry)).toBe(
      'poems, verse and poetry collections',
    );
  });

  it('counts only as a whole word', () => {
    const line = { name: 'Kurzgeschichten', language: 'de', and: 'und' };
    expect(wordsNotYetSaid('Geschichten, Novellen und Romane', line)).toBe(
      'Geschichten, Novellen und Romane',
    );
  });

  it('leaves one word without an "and", and the whole list when nothing else would be left', () => {
    const line = { name: 'Sad stories and poems', language: 'en', and: 'and' };
    expect(wordsNotYetSaid('stories, poems and books', line)).toBe('books');
    expect(wordsNotYetSaid('stories and poems', line)).toBe('stories and poems');
  });
});

describe.each(appPageLanguages)('the summaries in %s', (language) => {
  const words = listPageWordsIn(language);

  it.each(['fiction', 'poetry', 'drama', 'nonfiction'] as const satisfies ListPageForm[])(
    'say no word of the %s line twice, and keep at least one',
    (form) => {
      // The name of a page with a mood alone: the form's short words, then or before the mood.
      const labels = {
        categoryName: null,
        genreSlug: null,
        genreName: null,
        moodName: 'Mood',
        form,
      };
      const name = savedSearchName(labels, language);
      const line = { name, language, and: words.wordBeforeLast };
      const left = wordsNotYetSaid(words.formWords[form], line);
      const said = words.formWordsShort[form].split(` ${words.wordBeforeLast} `);
      const parts = left.split(new RegExp(`, | ${words.wordBeforeLast} `, 'u'));
      expect(parts.filter((part) => said.includes(part))).toEqual([]);
      expect(left).not.toBe('');
    },
  );

  it('start each sentence with a capital', () => {
    for (const sentence of [words.category, words.genre, words.mood, words.saved]) {
      const written = withFormWords(sentence, words.formWords.poetry, language);
      expect(written).not.toMatch(/\. \p{Ll}/u);
    }
  });
});

describe('the newest titles', () => {
  it('are only those in the language of the page', () => {
    expect(titlesInLanguage(shortStories.stories, 'en')).toEqual(['The Gift']);
    expect(listPageDescription(shortStories, 'Brand')).toContain('Newest: The Gift.');
  });

  it('stay away when no story is in that language, or the database did not say', () => {
    const russian = { ...shortStories, stories: shortStories.stories.slice(0, 1) };
    expect(listPageDescription(russian, 'Brand')).not.toContain('Newest');
    const unknown = { ...shortStories, stories: [{ title: 'The Gift', slug: 'the-gift' }] };
    expect(listPageDescription(unknown, 'Brand')).not.toContain('Newest');
  });

  it('follow a French sentence that starts with a capital', () => {
    const poems: ListPageHead = {
      ...shortStories,
      language: 'fr',
      form: 'poetry',
      searchName: 'Amour',
    };
    expect(listPageDescription({ ...poems, stories: [] }, 'Brand')).toContain(
      'gratuitement sur Brand. Poèmes, vers, poésie et recueils de poésie, un chapitre à la fois.',
    );
  });
});
