/**
 * Tests for the story statement (CALM-9s): the one sentence that tells people and search engines
 * what a story is. The words come from the real English and Romanian locale files.
 */
import { describe, expect, it } from 'vitest';

import englishReading from '@/locales/en/reading.json';
import romanianReading from '@/locales/ro/reading.json';

import {
  statementClosingLine,
  shortenForDescription,
  statementSentence,
  statementText,
  storyTypeOf,
  type StoryStatementFacts,
  tidyGenreTypeWords,
} from './story-statement';

const english = englishReading.storyFooter;
const romanian = romanianReading.storyFooter;

/** A plain English story with no genre; each test changes only what it needs. */
function factsWith(changes: Partial<StoryStatementFacts>): StoryStatementFacts {
  return {
    title: 'The Weather Station',
    categorySlug: 'fiction',
    genre: null,
    writerName: 'Lia Writes',
    languageCode: 'en',
    isMature: false,
    ...changes,
  };
}

/** The sentence as one line of text. */
function sentenceOf(facts: StoryStatementFacts, words = english): string {
  return statementSentence(facts, words, 'Brand')
    .map((piece) => piece.text)
    .join('');
}

describe('the story statement', () => {
  it('names the type of writing from the category', () => {
    expect(storyTypeOf('poetry')).toBe('poem');
    expect(storyTypeOf('nonfiction_essays')).toBe('essay');
    expect(storyTypeOf('plays')).toBe('play');
    expect(storyTypeOf('fiction')).toBe('story');
    expect(storyTypeOf(null)).toBe('story');
  });

  it('says what a story is, with the genre in lower case', () => {
    expect(sentenceOf(factsWith({ genre: 'Mystery' }))).toBe(
      'Read for free The Weather Station, a mystery story by Lia Writes, on Brand.',
    );
  });

  it('says a genre that already names the form once: "a lyric poem", "a short story" (SEO-PASS-1)', () => {
    expect(sentenceOf(factsWith({ categorySlug: 'poetry', genre: 'Lyric poetry' }))).toBe(
      'Read for free The Weather Station, a lyric poem by Lia Writes, on Brand.',
    );
    expect(sentenceOf(factsWith({ genre: 'Short stories' }))).toBe(
      'Read for free The Weather Station, a short story by Lia Writes, on Brand.',
    );
    expect(sentenceOf(factsWith({ categorySlug: 'plays', genre: 'Plays' }))).toBe(
      'Read for free The Weather Station, a play by Lia Writes, on Brand.',
    );
    expect(sentenceOf(factsWith({ categorySlug: 'poetry', genre: 'Elegies' }))).toBe(
      'Read for free The Weather Station, an elegy by Lia Writes, on Brand.',
    );
  });

  it('never changes the title, even when it holds the same words', () => {
    expect(
      sentenceOf(factsWith({ title: 'Plays play', categorySlug: 'plays', genre: 'Plays' })),
    ).toBe('Read for free Plays play, a play by Lia Writes, on Brand.');
  });

  it('uses "an" before a vowel', () => {
    expect(sentenceOf(factsWith({ categorySlug: 'nonfiction_essays' }))).toBe(
      'Read for free The Weather Station, a non-fiction book by Lia Writes, on Brand.',
    );
    expect(sentenceOf(factsWith({ genre: 'Adventure' }))).toBe(
      'Read for free The Weather Station, an adventure story by Lia Writes, on Brand.',
    );
  });

  it('keeps the title and the writer as their own pieces, for the cite and the profile link', () => {
    const pieces = statementSentence(factsWith({}), english, 'Brand');
    expect(pieces.filter((piece) => piece.kind === 'title')).toEqual([
      { kind: 'title', text: 'The Weather Station' },
    ]);
    expect(pieces.filter((piece) => piece.kind === 'writer')).toEqual([
      { kind: 'writer', text: 'Lia Writes' },
    ]);
  });

  it('reads in Romanian for a Romanian story', () => {
    const facts = factsWith({ title: 'Stația meteo', languageCode: 'ro', genre: 'Mister' });
    expect(sentenceOf(facts, romanian)).toBe(
      'Citește gratuit Stația meteo, o poveste din genul mister de Lia Writes, pe Brand.',
    );
  });

  it('adds only "For mature readers" for an 18+ story, then the blurb', () => {
    expect(statementText(factsWith({ isMature: true }), english, 'Brand', ' Rain at dawn. ')).toBe(
      'Read for free The Weather Station by Lia Writes on Brand. For mature readers. Rain at dawn.',
    );
  });

  it('leaves the blurb out when there is none', () => {
    expect(statementText(factsWith({}), english, 'Brand', '')).toBe(
      'Read for free The Weather Station by Lia Writes on Brand.',
    );
  });

  it('shortens a long description at a whole word, with "…"', () => {
    const text = 'word '.repeat(60);
    const short = shortenForDescription(text);
    expect(short.length).toBeLessThanOrEqual(155);
    expect(short.endsWith('word…')).toBe(true);
    expect(shortenForDescription('A short one.')).toBe('A short one.');
  });

  it('names a translation’s translator right after the writer', () => {
    const translated = factsWith({ translatorName: 'Ana Vlad', genre: 'Mystery' });
    expect(sentenceOf(translated)).toBe(
      'Read for free The Weather Station, a mystery story by Lia Writes, translated by Ana Vlad, on Brand.',
    );
    expect(sentenceOf(translated, romanian)).toContain('de Lia Writes, traducere de Ana Vlad, pe');
  });

  it('closes a story page with the line about the site and the first chapter', () => {
    const place = { isClassic: false, chapterName: null, isStoryPage: true };
    expect(statementClosingLine(english, factsWith({}), place, 'Brand')).toBe(
      'Brand is a free website to read and write stories online. Read the first chapter now, with no download, or add the story to the library to come back to it.',
    );
  });

  it('closes the reader with a line that names the chapter', () => {
    const place = { isClassic: false, chapterName: 'Chapter 3', isStoryPage: false };
    expect(statementClosingLine(english, factsWith({}), place, 'Brand')).toBe(
      'Read Chapter 3 of The Weather Station free online on Brand. Change the text size or switch to night mode, comment on any paragraph and continue from the same spot next time.',
    );
  });

  it("closes a classic's reader with the classic's line", () => {
    const place = { isClassic: true, chapterName: 'Chapter 3', isStoryPage: false };
    expect(statementClosingLine(english, factsWith({}), place, 'Brand')).toBe(
      "Read The Weather Station by Lia Writes free online on Brand: the full text, with no download. The source and license are named on the book's page.",
    );
  });
});

describe('tidyGenreTypeWords (SEO-PASS-1)', () => {
  it('says each doubled genre and type once and leaves other text alone', () => {
    expect(tidyGenreTypeWords('a lyric poetry poem')).toBe('a lyric poem');
    expect(tidyGenreTypeWords('a ghost stories story')).toBe('a ghost story');
    expect(tidyGenreTypeWords('an elegies poem')).toBe('an elegy');
    expect(tidyGenreTypeWords('a sonnets poem and a plays play')).toBe('a sonnet and a play');
    expect(tidyGenreTypeWords('a fairy tales story')).toBe('a fairy tale');
    expect(tidyGenreTypeWords('a screenplays play')).toBe('a screenplay');
    expect(tidyGenreTypeWords('an audio drama play')).toBe('an audio drama');
    expect(tidyGenreTypeWords('a song lyrics poem')).toBe('a song lyric');
    expect(tidyGenreTypeWords('o poezie lirică')).toBe('o poezie lirică');
  });
});
