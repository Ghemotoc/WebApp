/**
 * Tests for the chapter title's prompt (COOK-4f): a recipe asks for the dish, a how-to for the
 * project, and every other layout keeps "Chapter title".
 */
import { describe, expect, it } from 'vitest';
import en from '../../../locales/en/editor.json';
import ro from '../../../locales/ro/editor.json';
import { titlePromptKey } from './chapterTitlePrompt';

describe('titlePromptKey', () => {
  it('asks a recipe for the dish name', () => {
    expect(titlePromptKey('recipe')).toBe('titlePromptRecipe');
  });

  it('asks a how-to for the project name', () => {
    expect(titlePromptKey('how_to')).toBe('titlePromptHowTo');
  });

  it('keeps "Chapter title" for prose, plays and poems', () => {
    expect(titlePromptKey('prose')).toBe('titleLabel');
    expect(titlePromptKey('play')).toBe('titleLabel');
    expect(titlePromptKey('poem')).toBe('titleLabel');
  });

  it('has every prompt in English and Romanian', () => {
    for (const key of ['titlePromptRecipe', 'titlePromptHowTo', 'titleLabel']) {
      expect(en).toHaveProperty(key);
      expect(ro).toHaveProperty(key);
    }
  });
});
