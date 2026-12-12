/**
 * Tests for lib/storyWords.ts: a story's words so far, a chapter's own count, and the words
 * "2,140 words" the story page and the reader show (V85, Robert, 12 Dec 2026; boards B01, B02
 * and B05).
 */
import i18next, { type TFunction } from 'i18next';
import { describe, expect, it } from 'vitest';

import englishReading from '@/locales/en/reading.json';
import romanianReading from '@/locales/ro/reading.json';

import type { StoryPageChapter, StoryPageData } from '../api/storyPage';

import { chapterWordCount, wordCountText, wordsSoFar } from './storyWords';

/** A reading translator for one language, with the real locale files. */
async function readingText(language: 'en' | 'ro'): Promise<TFunction<'reading'>> {
  const instance = i18next.createInstance();
  await instance.init({
    lng: language,
    ns: ['reading'],
    defaultNS: 'reading',
    resources: { en: { reading: englishReading }, ro: { reading: romanianReading } },
    interpolation: { escapeValue: false },
  });
  return instance.getFixedT(language, 'reading') as TFunction<'reading'>;
}

/** A published chapter, changed as a test needs. */
function chapterWith(changes: Partial<StoryPageChapter>): StoryPageChapter {
  return {
    code: 'c1',
    number: 1,
    title: 'The lamp list',
    status: 'published',
    publishedAt: '2026-11-20T10:00:00Z',
    editedAt: null,
    wordCount: 2140,
    isTranslated: true,
    ...changes,
  } as StoryPageChapter;
}

/** A story page holding these chapters. */
function storyWith(chapters: StoryPageChapter[]): StoryPageData {
  return { chapters } as StoryPageData;
}

describe('wordCountText', () => {
  it('writes 2,140 words in English, with the comma between thousands', async () => {
    const t = await readingText('en');
    expect(wordCountText(t, 2140, 'en')).toBe('2,140 words');
  });

  it('writes 2.140 de cuvinte in Romanian, with the point between thousands', async () => {
    const t = await readingText('ro');
    expect(wordCountText(t, 2140, 'ro')).toBe('2.140 de cuvinte');
  });

  it('follows the plural: one word, and a few Romanian words without "de"', async () => {
    expect(wordCountText(await readingText('en'), 1, 'en')).toBe('1 word');
    const romanian = await readingText('ro');
    expect(wordCountText(romanian, 1, 'ro')).toBe('1 cuvânt');
    expect(wordCountText(romanian, 5, 'ro')).toBe('5 cuvinte');
  });
});

describe('chapterWordCount', () => {
  it('finds the open chapter in the story page list', () => {
    const story = storyWith([chapterWith({}), chapterWith({ code: 'c2', wordCount: 2480 })]);
    expect(chapterWordCount(story, 'c2')).toBe(2480);
  });

  it('has no count while the story page loads, or for a chapter without one', () => {
    expect(chapterWordCount(null, 'c1')).toBeNull();
    expect(chapterWordCount(storyWith([chapterWith({ wordCount: null })]), 'c1')).toBeNull();
    expect(chapterWordCount(storyWith([chapterWith({ wordCount: 0 })]), 'c1')).toBeNull();
    expect(chapterWordCount(storyWith([chapterWith({})]), 'missing')).toBeNull();
  });
});

describe('wordsSoFar', () => {
  it('adds up the published chapters only', () => {
    const story = storyWith([
      chapterWith({}),
      chapterWith({ code: 'c2', status: 'draft', wordCount: 900 }),
    ]);
    expect(wordsSoFar(story)).toBe(2140);
  });
});
