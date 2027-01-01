/**
 * Tests for a list page's name in search results when the genre's own name already says what is on
 * the page (S1-E5-48): "Ghost stories stories and novels" said the word twice.
 */
import { beforeAll, describe, expect, it } from 'vitest';

import danish from '../locales/da/searchPages.json';
import german from '../locales/de/searchPages.json';
import spanish from '../locales/es/searchPages.json';
import french from '../locales/fr/searchPages.json';
import italian from '../locales/it/searchPages.json';
import norwegian from '../locales/nb/searchPages.json';
import portuguese from '../locales/pt/searchPages.json';
import swedish from '../locales/sv/searchPages.json';

import { listSearchName, savedSearchName, type ListPageForm } from './listFormWords';
import { rememberLanguageTexts } from './otherLanguageTexts';

/** The languages that are remembered at run time, each with its search texts. */
const otherLanguages = {
  da: danish,
  de: german,
  es: spanish,
  fr: french,
  it: italian,
  nb: norwegian,
  pt: portuguese,
  sv: swedish,
};

beforeAll(() => {
  for (const [language, searchPages] of Object.entries(otherLanguages)) {
    rememberLanguageTexts(language, { searchPages });
  }
});

/** The search name of one genre, with a mood when given. */
function nameOf(language: string, genreName: string, form: ListPageForm, moodName?: string) {
  const labels = {
    categoryName: null,
    // Any slug that has no rule of its own.
    genreSlug: 'some_genre',
    genreName,
    moodName: moodName ?? null,
    form,
  };
  return savedSearchName(labels, language);
}

describe('a genre whose name says its form', () => {
  it.each([
    ['Ghost stories', 'fiction'],
    ['Short stories', 'fiction'],
    ['Fairy tales', 'fiction'],
    ['Funny stories for children', 'fiction'],
    ['Love poetry', 'poetry'],
    ['Screenplays', 'drama'],
    ['Personal essays', 'nonfiction'],
  ] as const)('says "%s" once in English', (genreName, form) => {
    expect(nameOf('en', genreName, form)).toBe(genreName);
  });

  it('keeps the mood in front in English', () => {
    expect(nameOf('en', 'Short stories', 'fiction', 'Scary')).toBe('Scary short stories');
  });

  it.each([
    ['ro', 'Poezie de dragoste', 'poetry'],
    ['sv', 'Kärleksdikter', 'poetry'],
    ['nb', 'Spøkelseshistorier', 'fiction'],
    ['da', 'Kærlighedsdigte', 'poetry'],
    ['de', 'Kurzgeschichten', 'fiction'],
    ['fr', 'Histoires d’école', 'fiction'],
    ['es', 'Cuentos', 'fiction'],
    ['it', 'Storie di fantasmi', 'fiction'],
    ['pt', 'Poesia de amor', 'poetry'],
  ] as const)('says it once in %s: %s', (language, genreName, form) => {
    expect(nameOf(language, genreName, form)).toBe(genreName);
  });

  it('keeps the mood after the genre in the other languages', () => {
    expect(nameOf('ro', 'Povești cu fantome', 'fiction', 'Trist')).toBe(
      'Povești cu fantome, Trist',
    );
  });

  it('says it once on the genre’s own page too', () => {
    const page = { name: 'Ghost stories', form: 'fiction', genreSlug: 'ghost_stories' } as const;
    expect(listSearchName(page, 'en')).toBe('Ghost stories');
  });
});

describe('a genre whose name does not say its form', () => {
  it('keeps the words that people search with', () => {
    expect(nameOf('en', 'Romance', 'fiction', 'Sad')).toBe('Sad romance stories and novels');
    expect(nameOf('pt', 'Romance', 'fiction')).toBe('Contos e romances: Romance');
    const page = { name: 'Romance', form: 'fiction', genreSlug: 'romance' } as const;
    expect(listSearchName(page, 'en')).toBe('Romance: stories and novels');
  });

  it('leaves a category and the genres with words of their own as they were', () => {
    const category = { name: 'Poetry', form: 'poetry', genreSlug: null } as const;
    expect(listSearchName(category, 'en')).toBe('Poetry: poems and verse');
    const sonnets = { name: 'Sonnets', form: 'poetry', genreSlug: 'sonnets' } as const;
    expect(listSearchName(sonnets, 'en')).toBe('Sonnets: poems and examples');
  });
});
