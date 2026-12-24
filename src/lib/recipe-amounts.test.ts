/**
 * Tests for the recipe scaler's sums and the amount and time helpers (COOK-2, board K01).
 */
import { describe, expect, it } from 'vitest';

import {
  clampServings,
  formatQuantity,
  isRecipeUnit,
  parseQuantity,
  RECIPE_UNITS,
  scaleQuantity,
  timeParts,
  totalRecipeMinutes,
} from './recipe-amounts';

describe('scaleQuantity', () => {
  it('halves 500 g when a recipe for 4 is cooked for 2', () => {
    expect(scaleQuantity(500, 4, 2)).toBe(250);
  });

  it('leaves a "to taste" row without a quantity alone', () => {
    expect(scaleQuantity(undefined, 4, 8)).toBeUndefined();
  });

  it('keeps the amount when the recipe has no serving number', () => {
    expect(scaleQuantity(3, 0, 6)).toBe(3);
  });
});

describe('formatQuantity', () => {
  it('rounds big amounts to whole numbers', () => {
    expect(formatQuantity(312.5, 'en')).toBe('313');
  });

  it('keeps one decimal under 10 and two under 1, in the reader’s language', () => {
    expect(formatQuantity(1.5, 'en')).toBe('1.5');
    expect(formatQuantity(0.25, 'ro')).toBe('0,25');
  });
});

describe('totalRecipeMinutes', () => {
  it('adds the times that are given', () => {
    expect(totalRecipeMinutes({ prep_minutes: 30, cook_minutes: 15 })).toBe(45);
  });

  it('has no total when no time is given', () => {
    expect(totalRecipeMinutes({})).toBeUndefined();
  });
});

describe('timeParts', () => {
  it('splits 80 minutes into 1 hour and 20 minutes', () => {
    expect(timeParts(80)).toEqual({ days: 0, hours: 1, minutes: 20 });
  });

  it('counts whole days for long preserving times', () => {
    expect(timeParts(2 * 1440 + 30)).toEqual({ days: 2, hours: 0, minutes: 30 });
  });
});

describe('clampServings and isRecipeUnit', () => {
  it('keeps servings between 1 and 99', () => {
    expect(clampServings(0)).toBe(1);
    expect(clampServings(150)).toBe(99);
    expect(clampServings(Number.NaN)).toBe(1);
  });

  it('knows the editor’s units and nothing else', () => {
    expect(isRecipeUnit('tbsp')).toBe(true);
    expect(isRecipeUnit('handful')).toBe(false);
  });

  it('offers dl between ml and l, for recipes from Sweden, Norway and Denmark (S1-E18-18)', () => {
    const milliliters = RECIPE_UNITS.indexOf('ml');
    expect(RECIPE_UNITS.slice(milliliters, milliliters + 3)).toEqual(['ml', 'dl', 'l']);
  });
});

describe('parseQuantity', () => {
  it('reads whole numbers, decimals with a point or a comma, and fractions', () => {
    expect(parseQuantity('2')).toBe(2);
    expect(parseQuantity('1.5')).toBe(1.5);
    expect(parseQuantity('0,5')).toBe(0.5);
    expect(parseQuantity('1/2')).toBe(0.5);
    expect(parseQuantity('1 1/2')).toBe(1.5);
  });

  it('leaves an empty field, zero and words without an amount', () => {
    expect(parseQuantity('  ')).toBeUndefined();
    expect(parseQuantity('0')).toBeUndefined();
    expect(parseQuantity('a pinch')).toBeUndefined();
    expect(parseQuantity('1/0')).toBeUndefined();
  });
});
