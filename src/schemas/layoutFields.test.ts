/**
 * Unit tests for the recipe and how-to fields contract (COOK-1). The database's own rules are in
 * supabase/tests/database/558-cook1-recipe-and-how-to-fields.test.sql; these prove the screens
 * read the same shape and list the same missing fields.
 */
import { describe, expect, it } from 'vitest';

import { howToFieldsSchema, missingLayoutFields, recipeFieldsSchema } from './layoutFields';

describe('the recipe and how-to fields', () => {
  it('reads a recipe as the database returns it', () => {
    const recipe = recipeFieldsSchema.parse({
      serves: { amount: 4, unit: 'people' },
      prep_minutes: 20,
      ingredients: [{ heading: 'For the dough' }, { quantity: 1.5, unit: 'cups', item: 'flour' }],
      steps: [{ text: 'Mix well.', timer_minutes: 10 }],
      allergens: ['gluten', 'milk'],
    });
    expect(recipe.ingredients).toHaveLength(2);
    expect(recipe.diet).toEqual([]);
  });

  it('refuses an allergen that is not on the EU list and a difficulty that is not offered', () => {
    expect(recipeFieldsSchema.safeParse({ allergens: ['bacon'] }).success).toBe(false);
    expect(howToFieldsSchema.safeParse({ difficulty: 'hard' }).success).toBe(false);
  });

  it('lists what a recipe still needs, and a heading alone is not an ingredient', () => {
    const fields = recipeFieldsSchema.parse({
      serves: { amount: 4 },
      ingredients: [{ heading: 'For the dough' }],
    });
    expect(missingLayoutFields('recipe', fields)).toEqual(['time', 'ingredients', 'steps']);
  });

  it('lists what a how-to still needs, and nothing once it is filled in', () => {
    expect(missingLayoutFields('how_to', howToFieldsSchema.parse({}))).toEqual([
      'difficulty',
      'time',
      'materials',
      'steps',
    ]);
    const filled = howToFieldsSchema.parse({
      difficulty: 'easy',
      total_minutes: 30,
      materials: [{ item: 'yarn' }],
      steps: [{ text: 'Loop the yarn.', check: 'tight' }],
    });
    expect(missingLayoutFields('how_to', filled)).toEqual([]);
    const risky = howToFieldsSchema.parse({ ...filled, risky_work: true });
    expect(missingLayoutFields('how_to', risky)).toEqual(['safety_notes']);
  });
});
