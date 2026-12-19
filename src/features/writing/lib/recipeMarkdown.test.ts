/**
 * Tests for the recipe's editing shape and its Markdown text (COOK-2, board K04).
 */
import { describe, expect, it } from 'vitest';

import {
  isRecipeEmpty,
  moveRow,
  recipeDraftFrom,
  recipeFieldsFrom,
  recipeProblems,
  stepsFromText,
} from './recipeDraft';
import { recipeToMarkdown, type RecipeTextLabels } from './recipeMarkdown';

const labels: RecipeTextLabels = {
  serves: 'Serves',
  prep: 'Prep',
  cook: 'Cook',
  rest: 'Rest',
  ingredients: 'Ingredients',
  steps: 'Steps',
  tips: 'Tips',
  storyBehind: 'The story behind it',
  contains: 'Contains',
  minutes: (minutes) => `${minutes} min`,
  unit: (unit) => (unit === 'to_taste' ? 'to taste' : unit),
  tick: (key) => key,
  locale: 'en',
};

const saved = {
  serves: { amount: 4 },
  prep_minutes: 30,
  cook_minutes: 15,
  ingredients: [
    { heading: 'Dough' },
    { quantity: 500, unit: 'g', item: 'floury potatoes', note: 'boiled' },
    { item: 'salt', unit: 'to_taste' },
  ],
  steps: [{ text: 'Knead the dough.', timer_minutes: 5 }, { text: 'Simmer.' }],
  tips: ['Use cold potatoes.'],
  story_behind: 'Made in September.',
  allergens: ['gluten', 'eggs'],
  diet: ['vegetarian'],
};

describe('recipeDraftFrom and recipeFieldsFrom', () => {
  it('a saved recipe comes back unchanged after a round trip through the editor', () => {
    const fields = recipeFieldsFrom(recipeDraftFrom(saved));
    expect(fields.serves).toEqual({ amount: 4, unit: undefined });
    expect(fields.ingredients).toEqual([
      { heading: 'Dough' },
      { quantity: 500, unit: 'g', item: 'floury potatoes', note: 'boiled' },
      { quantity: undefined, unit: 'to_taste', item: 'salt', note: undefined },
    ]);
    expect(fields.steps).toEqual([
      { text: 'Knead the dough.', timer_minutes: 5 },
      { text: 'Simmer.', timer_minutes: undefined },
    ]);
  });

  it('an unreadable value starts an empty recipe', () => {
    expect(isRecipeEmpty(recipeDraftFrom({ steps: 'nonsense' }))).toBe(true);
    expect(isRecipeEmpty(recipeDraftFrom(null))).toBe(true);
  });

  it('rows, steps and tips the writer left empty are not saved', () => {
    const draft = recipeDraftFrom(saved);
    draft.steps.push({ key: 'x', text: '  ', timer: '3' });
    draft.tips.push({ key: 'y', text: '' });
    draft.ingredients.push({ key: 'z', kind: 'item', quantity: '', unit: '', item: '', note: '' });
    const fields = recipeFieldsFrom(draft);
    expect(fields.steps).toHaveLength(2);
    expect(fields.tips).toHaveLength(1);
    expect(fields.ingredients).toHaveLength(3);
  });
});

describe('recipeProblems', () => {
  it('a new recipe misses serves, time, ingredients and steps', () => {
    expect(recipeProblems(recipeDraftFrom(null))).toEqual({
      missing: ['serves', 'time', 'ingredients', 'steps'],
      emptySteps: [],
    });
  });

  it('an empty step is named by its number', () => {
    const draft = recipeDraftFrom(saved);
    draft.steps.splice(1, 0, { key: 'x', text: '', timer: '' });
    expect(recipeProblems(draft)).toEqual({ missing: [], emptySteps: [2] });
  });
});

describe('moveRow', () => {
  it('moves a row up or down and leaves the list alone at either end', () => {
    expect(moveRow(['a', 'b', 'c'], 2, -1)).toEqual(['a', 'c', 'b']);
    expect(moveRow(['a', 'b', 'c'], 0, 1)).toEqual(['b', 'a', 'c']);
    expect(moveRow(['a', 'b', 'c'], 0, -1)).toEqual(['a', 'b', 'c']);
    expect(moveRow(['a', 'b', 'c'], 2, 1)).toEqual(['a', 'b', 'c']);
  });
});

describe('stepsFromText', () => {
  it('turns each paragraph into a step, so no word is lost', () => {
    const steps = stepsFromText('Boil the potatoes.\n\nMash them\nwell.\n\n\n');
    expect(steps.map((step) => step.text)).toEqual(['Boil the potatoes.', 'Mash them well.']);
  });

  it('splits a paragraph longer than a step can hold', () => {
    const long = `${'word '.repeat(500)}`.trim();
    const steps = stepsFromText(long);
    expect(steps.length).toBe(2);
    expect(steps.every((step) => step.text.length <= 2000)).toBe(true);
    expect(steps.map((step) => step.text).join(' ')).toBe(long);
  });
});

describe('recipeToMarkdown', () => {
  it('writes the recipe out in the reader order', () => {
    const markdown = recipeToMarkdown(recipeFieldsFrom(recipeDraftFrom(saved)), labels);
    expect(markdown).toBe(
      [
        'Serves 4 · Prep 30 min · Cook 15 min',
        '## Ingredients',
        '### Dough',
        '- 500 g floury potatoes (boiled)\n- to taste salt',
        '## Steps',
        '1. Knead the dough. (5 min)\n2. Simmer.',
        '## Tips',
        '- Use cold potatoes.',
        '## The story behind it',
        'Made in September.',
        'Contains: gluten, eggs · vegetarian',
      ].join('\n\n'),
    );
  });

  it('keeps the writer’s words as words, never formatting', () => {
    const markdown = recipeToMarkdown(
      recipeFieldsFrom(recipeDraftFrom({ steps: [{ text: '# Not a heading <b>' }] })),
      labels,
    );
    expect(markdown).toContain('1. \\# Not a heading \\<b\\>');
  });

  it('is empty for an empty recipe', () => {
    expect(recipeToMarkdown(recipeFieldsFrom(recipeDraftFrom(null)), labels)).toBe('');
  });
});
