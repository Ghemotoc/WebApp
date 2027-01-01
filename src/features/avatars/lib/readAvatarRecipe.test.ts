/**
 * Tests for reading a stored avatar recipe (ADMIN-2 part g, S1-E1-29). Who runs it: `npm test`.
 * The avatar's own check must agree with the schema of the recipe.
 */
import { describe, expect, it } from 'vitest';

import { avatarRecipeSchema } from '@/schemas/avatarRecipe';

import { readAvatarRecipe } from './readAvatarRecipe';

const whole: Record<string, unknown> = {
  style: 'micah',
  version: 1,
  skin: 'f9c9b6',
  hair: 'fonze',
  hairColour: '000000',
  eyebrows: 'up',
  eyes: 'eyes',
  mouth: 'smile',
  nose: 'curve',
  facialHair: 'none',
  glasses: 'none',
  earrings: 'none',
  extrasColour: 'd2eff3',
  shirt: 'collared',
  shirtColour: '6bd9e9',
  background: 'ffffff',
};

/** The whole recipe without one of its fields. */
function without(field: string) {
  return Object.fromEntries(Object.entries(whole).filter(([name]) => name !== field));
}

/** A whole recipe, one without each field, one with a bad value in each, and other damage. */
const recipes: unknown[] = [
  whole,
  ...Object.keys(whole).map(without),
  ...Object.keys(whole).map((field) => ({ ...whole, [field]: '<svg>' })),
  ...Object.keys(whole).map((field) => ({ ...without(field), other: 'none' })),
  { ...whole, skin: 'F9C9B6' },
  { ...whole, hair: 'a'.repeat(25) },
  { ...whole, hair: '' },
  { ...whole, version: '1' },
  { ...whole, other: 'none' },
  null,
  [],
  'micah',
];

describe('readAvatarRecipe', () => {
  it.each(recipes.map((recipe) => [JSON.stringify(recipe), recipe]))(
    'reads %s as the recipe’s schema does',
    (_words, recipe) => {
      const expected = avatarRecipeSchema.safeParse(recipe);
      expect(readAvatarRecipe(recipe)).toEqual(expected.success ? expected.data : null);
    },
  );
});
