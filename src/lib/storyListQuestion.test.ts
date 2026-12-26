/**
 * Tests for what a list asks the database (S1-E5-39): which lists follow the languages someone
 * reads (MARKETS-2c; database side in supabase/tests/database/358-reading-languages.test.sql) and
 * which languages come first on the classics (CLASSICS-ORDER; 424-languages-first.test.sql).
 */
import { describe, expect, it } from 'vitest';

import {
  everyLanguage,
  followsReadingLanguages,
  languageFilterFor,
  languagesFirstFor,
  storyListQuestion,
  type AskedList,
} from './storyListQuestion';

/** A list with nothing picked. */
function list(kind: string): AskedList {
  return { kind, key: null, languageCode: null, sortOrder: null };
}

describe('the language filter a list sends', () => {
  it('sends the languages someone reads on Discover’s lists, separated by commas', () => {
    expect(languageFilterFor(list('updated'), ['sv', 'en'])).toBe('sv,en');
  });

  it('lets a language picked in the filter win', () => {
    expect(languageFilterFor({ ...list('popular'), languageCode: 'ro' }, ['sv', 'en'])).toBe('ro');
  });

  it('turns the filter off for "Any language"', () => {
    expect(
      languageFilterFor({ ...list('updated'), languageCode: everyLanguage }, ['sv']),
    ).toBeNull();
  });

  it('shows every language in a library, a reading list, a writer’s page and search', () => {
    expect(followsReadingLanguages('library')).toBe(false);
    expect(followsReadingLanguages('reading_list')).toBe(false);
    expect(followsReadingLanguages('writer')).toBe(false);
    expect(followsReadingLanguages('search')).toBe(false);
    expect(languageFilterFor({ ...list('writer'), key: 'lia' }, ['sv'])).toBeNull();
  });
});

describe("the classics put the reader's languages first (CLASSICS-ORDER)", () => {
  const picked = { languages: ['sv', 'en'], isDefault: false, interfaceLanguage: 'ro' };
  const nonePicked = { languages: ['ro', 'en'], isDefault: true, interfaceLanguage: 'ro' };

  it('a reader who picked reading languages gets those first on the classics', () => {
    expect(languagesFirstFor(list('classics'), picked)).toBe('sv,en');
  });

  it('a reader who picked none gets the interface language first', () => {
    expect(languagesFirstFor(list('classics'), nonePicked)).toBe('ro');
  });

  it('"Every language" on the classics See all keeps the reader\'s languages first', () => {
    expect(languagesFirstFor({ ...list('classics'), languageCode: 'any' }, picked)).toBe('sv,en');
  });

  it('one language picked, or a sort chosen, leaves the order alone', () => {
    expect(languagesFirstFor({ ...list('classics'), languageCode: 'ru' }, picked)).toBeNull();
    expect(languagesFirstFor({ ...list('classics'), sortOrder: 'title_az' }, picked)).toBeNull();
  });

  it('other lists keep their own order', () => {
    expect(languagesFirstFor(list('popular'), picked)).toBeNull();
  });
});

describe('the question a list asks', () => {
  const reader = { languages: ['ro'], isDefault: true, interfaceLanguage: 'ro' };
  const part = { pageSize: 20, offset: 40 };

  it('names no sort nobody picked, so the database uses the list’s own', () => {
    expect(storyListQuestion(list('classics'), reader, part)).toEqual({
      list_kind: 'classics',
      languages_first: 'ro',
      page_size: 20,
      page_offset: 40,
    });
  });

  it('names a picked sort alone', () => {
    const popular = { ...list('classics'), sortOrder: 'popular' };
    expect(storyListQuestion(popular, reader, part)).toEqual({
      list_kind: 'classics',
      sort_order: 'popular',
      page_size: 20,
      page_offset: 40,
    });
  });
});
