/**
 * Tests for the tag of a prompt's stories (S1-E11-105): the reader's language first, then English.
 */
import { describe, expect, it } from 'vitest';

import { promptTagName, storyPromptFrom } from './promptTagName';

describe('promptTagName', () => {
  const names = { en: 'The suitcase', sv: 'Resväskan' };

  it('gives the name in the page’s language', () => {
    expect(promptTagName(names, 'sv')).toEqual({ name: 'Resväskan', language: 'sv' });
  });

  it('gives the English name when the language has none', () => {
    expect(promptTagName(names, 'fr')).toEqual({ name: 'The suitcase', language: 'en' });
  });

  it('gives nothing for a prompt without a short name', () => {
    expect(promptTagName({}, 'en')).toBeNull();
  });
});

describe('storyPromptFrom', () => {
  it('reads the database’s answer', () => {
    expect(
      storyPromptFrom({ prompt_id: 'p1', prompt_kind: 'campaign', names: { en: 'Oz retold' } }),
    ).toEqual({ promptId: 'p1', kind: 'campaign', names: { en: 'Oz retold' } });
  });

  it('gives nothing for a story without a prompt, or an answer saved before prompts had tags', () => {
    expect(storyPromptFrom(null)).toBeNull();
    expect(storyPromptFrom(undefined)).toBeNull();
  });
});
