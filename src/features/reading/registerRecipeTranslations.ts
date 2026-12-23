/**
 * Adds the recipe reader's texts (the "recipes" namespace: the facts row, the servings scaler,
 * ticks, timers and the food safety line; story COOK-2b, board K01) the first time a Recipe
 * chapter renders.
 *
 * Why not in the reading namespace: the reading texts travel in the chapter reader's first
 * download, which sits at its budget (scripts/check-bundle-size.ts). Only Recipe chapters need
 * these words, and the recipe view is a lazy chunk, so they travel with it, both languages
 * together. Same pattern as registerMatureGateTranslations.ts.
 * Who calls it: the components in recipe/, through useRecipeTranslation().
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishRecipes from '@/locales/en/recipes.json';
import romanianRecipes from '@/locales/ro/recipes.json';

const recipeTranslations = createNamespaceTranslations('recipes', romanianRecipes, englishRecipes);

/**
 * useTranslation('recipes'), after making sure the texts are registered.
 *
 * @returns what useTranslation('recipes') returns: t and the i18n instance
 */
export const useRecipeTranslation = recipeTranslations.useNamespaceTranslation;
