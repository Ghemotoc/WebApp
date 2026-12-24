/**
 * Tests for recipeReading (COOK-2b, board K01): reading a Recipe chapter's stored fields, the
 * amount each ingredient shows at the chosen servings, and the ticks kept on this device.
 */
import { afterEach, describe, expect, it } from 'vitest';

import {
  ingredientAmountText,
  readRecipeFields,
  readTicks,
  recipeServes,
  saveTicks,
  type AmountWords,
} from './recipeReading';

/** English unit words, as the recipes texts give them. */
function englishWords(recipeServes: number, chosenServes: number): AmountWords {
  return { recipeServes, chosenServes, locale: 'en', unitWord: (unit) => `[${unit}]` };
}

describe('readRecipeFields', () => {
  it('reads a recipe with ingredients and steps', () => {
    const fields = readRecipeFields({
      serves: { amount: 4 },
      ingredients: [{ heading: 'For the dough' }, { quantity: 250, unit: 'g', item: 'flour' }],
      steps: [{ text: 'Mix.', timer_minutes: 10 }],
    });
    expect(fields?.ingredients).toHaveLength(2);
    expect(fields === null ? 0 : recipeServes(fields)).toBe(4);
  });

  it('gives null for fields the schema refuses, so the chapter text shows', () => {
    expect(readRecipeFields({ steps: [{ text: 5 }] })).toBeNull();
    expect(readRecipeFields('not a recipe')).toBeNull();
    expect(readRecipeFields(null)).toBeNull();
    expect(readRecipeFields(undefined)).toBeNull();
  });

  it('gives null for a recipe with neither ingredients nor steps', () => {
    expect(readRecipeFields({ serves: { amount: 2 }, tips: ['Serve warm.'] })).toBeNull();
  });

  it('counts no servings as 0, so the scaler hides', () => {
    const fields = readRecipeFields({ steps: [{ text: 'Mix.' }] });
    expect(fields === null ? -1 : recipeServes(fields)).toBe(0);
  });
});

describe('ingredientAmountText', () => {
  it('scales an amount with the servings', () => {
    expect(ingredientAmountText({ quantity: 200, unit: 'g' }, englishWords(4, 6))).toBe('300 [g]');
  });

  it('moves 1000 g or more up to kg, as board K01 shows "1.5 kg"', () => {
    expect(ingredientAmountText({ quantity: 750, unit: 'g' }, englishWords(4, 8))).toBe('1.5 [kg]');
    expect(ingredientAmountText({ quantity: 500, unit: 'ml' }, englishWords(1, 2))).toBe('1 [l]');
  });

  it('scales dl like any other unit and keeps it in dl, as Nordic recipes do (S1-E18-18)', () => {
    expect(ingredientAmountText({ quantity: 3, unit: 'dl' }, englishWords(4, 2))).toBe('1.5 [dl]');
    expect(ingredientAmountText({ quantity: 6, unit: 'dl' }, englishWords(4, 8))).toBe('12 [dl]');
  });

  it('keeps a unit the writer typed themselves as written', () => {
    expect(ingredientAmountText({ quantity: 2, unit: 'cloves' }, englishWords(2, 4))).toBe(
      '4 cloves',
    );
  });

  it('never changes an amount without a quantity, such as "to taste"', () => {
    expect(ingredientAmountText({ unit: 'to_taste', item: 'salt' }, englishWords(4, 8))).toBe(
      '[to_taste]',
    );
  });

  it('gives no amount for a row with neither quantity nor unit', () => {
    expect(ingredientAmountText({ item: 'a pinch of love' }, englishWords(4, 8))).toBe('');
  });
});

describe('ticks on this device', () => {
  afterEach(() => window.localStorage.clear());

  it('keeps the ticks for one chapter and gives them back', () => {
    saveTicks('chapter-1', [0, 3]);
    expect(readTicks('chapter-1')).toEqual([0, 3]);
    expect(readTicks('chapter-2')).toEqual([]);
  });

  it('removes the entry when no ticks are left', () => {
    saveTicks('chapter-1', [1]);
    saveTicks('chapter-1', []);
    expect(window.localStorage.getItem('recipe-ticks:chapter-1')).toBeNull();
  });

  it('ignores a damaged entry', () => {
    window.localStorage.setItem('recipe-ticks:chapter-1', '{oops');
    expect(readTicks('chapter-1')).toEqual([]);
    window.localStorage.setItem('recipe-ticks:chapter-1', '["a", 2, 1.5]');
    expect(readTicks('chapter-1')).toEqual([2]);
  });
});
