/**
 * readAvatarRecipe: a stored avatar recipe, checked without a library (ADMIN-2 part g, S1-E1-29).
 *
 * Who calls it: api/avatarRecipe.ts, for every round avatar. The same shape as avatarRecipeSchema in
 * src/schemas/avatarRecipe.ts and as avatar_recipe_valid() in the database; readAvatarRecipe.test.ts
 * compares it with the schema. Every page draws avatars, so this check stays free of zod
 * (src/lib/plainChecks.ts says why).
 */
import { hasFields, isText } from '@/lib/plainChecks';
import type { AvatarRecipe } from '@/schemas/avatarRecipe';

/** A colour as six lower-case hex digits, without "#". */
const hexColour = /^[0-9a-f]{6}$/;

/** A part's name: 1 to 24 letters or digits. */
const partName = /^[A-Za-z0-9]{1,24}$/;

/** What each part of a recipe has to look like; TypeScript fails when a part is missing here. */
const partPatterns: Record<Exclude<keyof AvatarRecipe, 'style' | 'version'>, RegExp> = {
  skin: hexColour,
  hair: partName,
  hairColour: hexColour,
  eyebrows: partName,
  eyes: partName,
  mouth: partName,
  nose: partName,
  facialHair: partName,
  glasses: partName,
  earrings: partName,
  extrasColour: hexColour,
  shirt: partName,
  shirtColour: hexColour,
  background: hexColour,
};

/** How many fields a recipe has: every part, the style and the version, and nothing else. */
const fieldCount = Object.keys(partPatterns).length + 2;

/**
 * Says whether a stored value is a whole recipe, so nothing but a look reaches the drawing.
 *
 * @param stored - the recipe as the database gives it
 * @returns true for a recipe with every part and no other field
 */
function isAvatarRecipe(stored: unknown): stored is AvatarRecipe {
  if (!hasFields(stored) || Object.keys(stored).length !== fieldCount) return false;
  if (stored.style !== 'micah' || stored.version !== 1) return false;
  return Object.entries(partPatterns).every(([part, pattern]) => {
    const value = stored[part];
    return isText(value) && pattern.test(value);
  });
}

/**
 * Reads a stored recipe.
 *
 * @param stored - the recipe as the database gives it
 * @returns the recipe, or null for the initials
 */
export function readAvatarRecipe(stored: unknown): AvatarRecipe | null {
  return isAvatarRecipe(stored) ? stored : null;
}
