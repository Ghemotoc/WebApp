/**
 * Tests for the addresses and search words of the writing prompts (src/lib/promptLibrary.ts).
 */
import { describe, expect, it } from 'vitest';

import { interfaceLanguages } from '@/schemas/interfaceLanguages';

import {
  genreOfPromptTopic,
  genresFromPromptAddress,
  onePromptWords,
  parsePromptsPath,
  promptListPath,
  topicsOfKind,
  topicsWithPrompts,
  writingKinds,
} from './promptLibrary';

/** The library's texts, one file for each language. */
const texts = import.meta.glob<{ topics: Record<string, Record<string, object>> }>(
  '../locales/*/prompts.json',
  { eager: true, import: 'default' },
);

describe('the addresses of the writing prompts', () => {
  it('reads the address it writes for every kind and topic', () => {
    for (const kind of writingKinds) {
      for (const topic of [null, ...topicsOfKind[kind]]) {
        expect(parsePromptsPath(promptListPath(kind, topic))).toEqual({
          page: 'list',
          kind,
          topic,
        });
      }
    }
  });

  it('finds a prompt by the number at the end, whatever its name says', () => {
    const page = { page: 'prompt', number: 2 };
    expect(parsePromptsPath('/prompts/the-quiet-dragon-2')).toMatchObject(page);
    expect(parsePromptsPath('/prompts/2')).toMatchObject(page);
  });

  it('knows the main page and the earlier prompts, also with a slash at the end', () => {
    expect(parsePromptsPath('/prompts/')).toEqual({ page: 'main' });
    expect(parsePromptsPath('/prompts/earlier')).toEqual({ page: 'earlier' });
  });

  it('refuses an address no page can have', () => {
    const wrong = [
      '/prompts/dragon',
      '/prompts/dragon-0',
      '/prompts/Dragon-2',
      '/prompts/poems/fantasy',
      '/prompts/poems/nature/2',
      '/prompts/earlier/nature',
      '/other/poems',
    ];
    for (const path of wrong) expect(parsePromptsPath(path), path).toBeNull();
  });
});

describe('the words of the writing prompts', () => {
  it('has a label and a heading for every topic in every language', () => {
    expect(Object.keys(texts)).toHaveLength(interfaceLanguages.length);
    for (const [file, { topics }] of Object.entries(texts)) {
      for (const kind of writingKinds) {
        const named = Object.keys(topics[kind] ?? {}).sort();
        expect(named, `${file} ${kind}`).toEqual([...topicsOfKind[kind]].sort());
      }
    }
  });

  it('gives film and audio prompts the genre that sets their layout', () => {
    expect(genreOfPromptTopic('film-scenes')).toBe('screenplays');
    expect(genreOfPromptTopic('for-the-ear')).toBe('audio_drama');
    expect(genreOfPromptTopic('nature')).toBeNull();
    expect(genresFromPromptAddress('audio_drama')).toEqual(['audio_drama']);
    expect(genresFromPromptAddress('romance')).toEqual([]);
    expect(genresFromPromptAddress(null)).toEqual([]);
  });

  it('offers only the topics that have a prompt, in the page’s order', () => {
    expect(topicsWithPrompts({ poem: { nature: 2, love: 1, sad: 0 } }, 'poem')).toEqual([
      'love',
      'nature',
    ]);
    expect(topicsWithPrompts({}, 'play')).toEqual([]);
  });

  it('cuts a prompt’s words after a whole word for the description', () => {
    const words = onePromptWords(() => 'A title', {
      name: 'Long',
      words: 'word '.repeat(60).trim(),
    });
    expect(words.description.length).toBeLessThanOrEqual(155);
    expect(words.description).toMatch(/word…?$/);
  });
});
