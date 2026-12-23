/**
 * Tests for the home page's Recipe and How-to boxes (S1-E11-85).
 * Proves: filled boxes become headings with a list or numbered steps, empty boxes leave nothing
 * behind, typed marks stay plain words, and the word count adds the boxes up.
 * Who runs it: `npm test` (Vitest).
 */
import { describe, expect, it } from 'vitest';

import { countSketchFieldWords, sketchFieldsMarkdown } from './sketchFields';

/** The box's own name as its heading. */
const headingFor = (name: string) => name;

describe('sketchFields', () => {
  it('writes a recipe as headings, a list and numbered steps', () => {
    const values = { serves: '4', ingredients: '3 eggs\n\nflour ', steps: 'Mix.\nBake.' };
    expect(sketchFieldsMarkdown('recipe', values, headingFor)).toBe(
      '## serves\n\n4\n\n## ingredients\n\n- 3 eggs\n- flour\n\n## steps\n\n1. Mix.\n2. Bake.',
    );
    expect(countSketchFieldWords('recipe', values)).toBe(6);
  });

  it('leaves empty boxes out and keeps typed marks as plain words', () => {
    expect(sketchFieldsMarkdown('howTo', { tools: '*saw*', steps: ' ' }, headingFor)).toBe(
      '## tools\n\n- \\*saw\\*',
    );
    expect(sketchFieldsMarkdown('howTo', {}, headingFor)).toBe('');
  });

  it('counts only the boxes of the open layout', () => {
    expect(countSketchFieldWords('howTo', { serves: '4 people', materials: 'old planks' })).toBe(2);
  });
});
