/**
 * Tests for the saved-search addresses (SAVED-1): each combination of form, genre and mood has
 * exactly one address, and the address reads back into the same filters.
 */
import { describe, expect, it } from 'vitest';

import { savedSearchHeading, savedSearchName } from './listFormWords';
import { parseSavedSearchSegments, repeatsShorterSearch, savedSearchPath } from './savedSearch';

/** The moods the tests know: a mood and a genre never share a slug. */
const isMood = (slug: string) => ['sad', 'hopeful'].includes(slug);

describe('savedSearchPath', () => {
  it('keeps one label on its own page and gives two or three one combined address', () => {
    expect(savedSearchPath({ categorySlug: null, genreSlug: 'romance', moodSlug: null })).toBe(
      '/discover/g/romance',
    );
    expect(savedSearchPath({ categorySlug: null, genreSlug: null, moodSlug: 'sad' })).toBe(
      '/discover/m/sad',
    );
    expect(savedSearchPath({ categorySlug: 'poetry', genreSlug: null, moodSlug: 'sad' })).toBe(
      '/discover/poetry/sad',
    );
    expect(
      savedSearchPath({ categorySlug: 'fiction', genreSlug: 'romance', moodSlug: 'sad' }),
    ).toBe('/discover/fiction/romance/sad');
  });

  it('gives no address to no filter, a form alone, or "plays" as a genre with no form in front', () => {
    expect(savedSearchPath({ categorySlug: null, genreSlug: null, moodSlug: null })).toBeNull();
    expect(savedSearchPath({ categorySlug: 'poetry', genreSlug: null, moodSlug: null })).toBeNull();
    expect(savedSearchPath({ categorySlug: null, genreSlug: 'plays', moodSlug: 'sad' })).toBeNull();
  });
});

describe('parseSavedSearchSegments', () => {
  it('reads every address savedSearchPath writes back into the same filters', () => {
    const searches = [
      { categorySlug: 'poetry', genreSlug: null, moodSlug: 'sad' },
      { categorySlug: 'fiction', genreSlug: 'romance', moodSlug: null },
      { categorySlug: null, genreSlug: 'romance', moodSlug: 'sad' },
      { categorySlug: 'fiction', genreSlug: 'romance', moodSlug: 'hopeful' },
    ];
    for (const search of searches) {
      const segments = (savedSearchPath(search) ?? '').split('/').slice(2);
      expect(parseSavedSearchSegments(segments, isMood)).toEqual(search);
    }
  });

  it('refuses addresses that mean something else or no saved search', () => {
    expect(parseSavedSearchSegments(['all', 'popular'], isMood)).toBeNull();
    expect(parseSavedSearchSegments(['sad', 'romance'], isMood)).toBeNull();
    expect(parseSavedSearchSegments(['romance', 'fantasy'], isMood)).toBeNull();
    expect(parseSavedSearchSegments(['poetry', 'sad', 'romance'], isMood)).toBeNull();
    expect(parseSavedSearchSegments(['Poetry', 'sad'], isMood)).toBeNull();
    expect(parseSavedSearchSegments(['poetry'], isMood)).toBeNull();
  });
});

describe('saved-search names', () => {
  it('says "sad poems" in English and the form first in Romanian', () => {
    const labels = {
      categoryName: 'Poetry',
      genreSlug: null,
      genreName: null,
      moodName: 'Sad',
      form: 'poetry' as const,
    };
    expect(savedSearchHeading(labels)).toBe('Poetry · Sad');
    expect(savedSearchName(labels, 'en')).toMatch(/^Sad poems/);
    expect(savedSearchName({ ...labels, moodName: 'Trist' }, 'ro')).toMatch(/^Poezii.*: Trist$/);
  });

  it('puts the mood before a genre in lower case in English', () => {
    const labels = {
      categoryName: null,
      genreSlug: 'romance',
      genreName: 'Romance',
      moodName: 'Sad',
      form: 'fiction' as const,
    };
    expect(savedSearchName(labels, 'en')).toMatch(/^Sad romance /);
  });

  it.each([
    ['ghost_stories', 'Ghost stories', 'fiction', 'Ghost stories'],
    ['short_stories', 'Short stories', 'fiction', 'Short stories'],
    ['love_poetry', 'Love poetry', 'poetry', 'Love poetry'],
    ['personal_essays', 'Personal essays', 'nonfiction', 'Personal essays'],
    ['screenplays', 'Screenplays', 'drama', 'Screenplays'],
    ['audio_drama', 'Audio drama', 'drama', 'Audio drama'],
    ['song_lyrics', 'Song lyrics', 'poetry', 'Song lyrics'],
    ['romance', 'Romance', 'fiction', 'Romance stories and novels'],
  ] as const)('says the kind of writing once for %s', (genreSlug, genreName, form, name) => {
    const labels = { categoryName: null, genreSlug, genreName, moodName: null, form };
    expect(savedSearchName(labels, 'en')).toBe(name);
    // With a mood in front the genre reads in lower case.
    expect(savedSearchName({ ...labels, moodName: 'Sad' }, 'en')).toBe(
      `Sad ${name.charAt(0).toLowerCase()}${name.slice(1)}`,
    );
  });

  it('leaves out a link that repeats a shorter page', () => {
    const plays = { categorySlug: 'plays', genreSlug: 'plays', moodSlug: 'sad' };
    expect(repeatsShorterSearch(plays)).toBe(true);
    expect(repeatsShorterSearch({ ...plays, genreSlug: null })).toBe(false);
    expect(repeatsShorterSearch({ ...plays, moodSlug: null })).toBe(false);
    expect(repeatsShorterSearch({ ...plays, genreSlug: 'monologues' })).toBe(false);
  });
});
