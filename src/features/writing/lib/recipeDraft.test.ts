/**
 * The recipe editor's draft (COOK-2a, board K04): reading what the database holds, writing the
 * fields to save, the problems a refused publish shows, moving rows and turning text into steps.
 */
import { describe, expect, it } from 'vitest';

import {
  isRecipeEmpty,
  MAXIMUM_RECIPE_STEPS,
  MAXIMUM_STEP_LENGTH,
  moveRow,
  parseMinutes,
  recipeDraftFrom,
  recipeFieldsFrom,
  recipeProblems,
  stepsFromText,
} from './recipeDraft';

/** A filled recipe as the database holds it. */
const savedSoup = {
  serves: { amount: 4, unit: 'bowls' },
  prep_minutes: 15,
  cook_minutes: 40,
  ingredients: [
    { heading: 'Soup' },
    { quantity: 1.5, unit: 'l', item: 'water' },
    { item: 'salt', note: 'to taste' },
  ],
  steps: [{ text: 'Boil the water.', timer_minutes: 10 }, { text: 'Add the salt.' }],
  tips: ['Use a wide pot.'],
  allergens: ['celery'],
  diet: ['vegan'],
};

describe('recipeDraftFrom and recipeFieldsFrom', () => {
  it('turns saved fields into typed text and back without losing anything', () => {
    const draft = recipeDraftFrom(savedSoup);
    expect(draft.servesAmount).toBe('4');
    expect(draft.prepMinutes).toBe('15');
    expect(draft.restMinutes).toBe('');
    expect(draft.ingredients[0]).toMatchObject({ kind: 'heading', heading: 'Soup' });
    expect(draft.ingredients[1]).toMatchObject({ kind: 'item', quantity: '1.5', unit: 'l' });
    expect(draft.steps[0]).toMatchObject({ text: 'Boil the water.', timer: '10' });
    const fields = recipeFieldsFrom(draft);
    expect(fields.serves).toEqual({ amount: 4, unit: 'bowls' });
    expect(fields.ingredients).toEqual(savedSoup.ingredients);
    expect(fields.steps).toEqual([
      { text: 'Boil the water.', timer_minutes: 10 },
      { text: 'Add the salt.', timer_minutes: undefined },
    ]);
    expect(fields.allergens).toEqual(['celery']);
  });

  it('starts empty from nothing or from something unreadable', () => {
    expect(isRecipeEmpty(recipeDraftFrom(null))).toBe(true);
    expect(isRecipeEmpty(recipeDraftFrom({ steps: 'not a list' }))).toBe(true);
  });

  it('leaves out rows, steps and tips the writer added and left empty', () => {
    const draft = recipeDraftFrom(savedSoup);
    draft.ingredients.push({ key: 'x', kind: 'item', quantity: '', unit: '', item: ' ', note: '' });
    draft.tips.push({ key: 'y', text: '   ' });
    const fields = recipeFieldsFrom(draft);
    expect(fields.ingredients).toHaveLength(3);
    expect(fields.tips).toEqual(['Use a wide pot.']);
  });
});

describe('recipeProblems', () => {
  it('names every required part of an empty recipe', () => {
    expect(recipeProblems(recipeDraftFrom(null)).missing).toEqual(
      expect.arrayContaining(['serves', 'time', 'ingredients', 'steps']),
    );
  });

  it('has nothing missing in a filled recipe, and names an empty step by its number', () => {
    const draft = recipeDraftFrom(savedSoup);
    expect(recipeProblems(draft)).toEqual({ missing: [], emptySteps: [] });
    draft.steps.splice(1, 0, { key: 'blank', text: ' ', timer: '' });
    expect(recipeProblems(draft).emptySteps).toEqual([2]);
  });
});

describe('parseMinutes', () => {
  it('reads whole minutes only', () => {
    expect(parseMinutes(' 12 ')).toBe(12);
    expect(parseMinutes('')).toBeUndefined();
    expect(parseMinutes('1.5')).toBeUndefined();
    expect(parseMinutes('ten')).toBeUndefined();
  });
});

describe('moveRow', () => {
  it('moves a row up or down and keeps the list at its ends', () => {
    expect(moveRow(['a', 'b', 'c'], 1, -1)).toEqual(['b', 'a', 'c']);
    expect(moveRow(['a', 'b', 'c'], 1, 1)).toEqual(['a', 'c', 'b']);
    expect(moveRow(['a', 'b', 'c'], 0, -1)).toEqual(['a', 'b', 'c']);
    expect(moveRow(['a', 'b', 'c'], 2, 1)).toEqual(['a', 'b', 'c']);
  });
});

describe('stepsFromText', () => {
  it('makes one step a paragraph and skips blank ones', () => {
    const steps = stepsFromText('Chop the onion.\n\n\n  Fry it   gently.\n\n');
    expect(steps.map((step) => step.text)).toEqual(['Chop the onion.', 'Fry it gently.']);
  });

  it('splits a paragraph longer than a step holds at a space', () => {
    const word = 'stir ';
    const long = word.repeat(Math.ceil((MAXIMUM_STEP_LENGTH * 1.5) / word.length)).trim();
    const steps = stepsFromText(long);
    expect(steps).toHaveLength(2);
    expect(steps.every((step) => step.text.length <= MAXIMUM_STEP_LENGTH)).toBe(true);
    expect(steps.map((step) => step.text).join(' ')).toBe(long);
  });

  it('keeps at most the steps a recipe holds', () => {
    const text = Array.from({ length: MAXIMUM_RECIPE_STEPS + 5 }, (_, i) => `Step ${i}`).join(
      '\n\n',
    );
    expect(stepsFromText(text)).toHaveLength(MAXIMUM_RECIPE_STEPS);
  });
});
