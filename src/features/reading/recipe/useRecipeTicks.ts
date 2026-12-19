/**
 * useRecipeTicks: the ingredients a reader ticked while cooking (COOK-2b, board K01). The ticks
 * stay on this device only, never sent anywhere, and the screen says so ("Ticks stay on this
 * device", with Clear ticks; cookbooks skills review, 18 Dec 2026).
 * Who calls it: RecipeIngredients, and the how-to reader's lists and steps (COOK-3b). What it calls: readTicks() and saveTicks() (recipeReading.ts).
 */
import { useState } from 'react';

import { readTicks, saveTicks } from './recipeReading';

/** The ticks and the two actions on them. */
export interface RecipeTicks {
  isTicked: (place: number) => boolean;
  toggle: (place: number) => void;
  clear: () => void;
  hasTicks: boolean;
}

/**
 * Reads this chapter's ticks once and keeps every change on this device.
 *
 * @param chapterId - the chapter's ID, the key the ticks are kept under
 * @param list - a how-to's list ("materials", "tools", "steps", COOK-3b); "" for a recipe
 * @returns the ticks, toggle and clear
 */
export function useRecipeTicks(chapterId: string, list = ''): RecipeTicks {
  const [ticked, setTicked] = useState<number[]>(() => readTicks(chapterId, list));
  /** Keeps the new ticks on screen and on this device. */
  function change(next: number[]) {
    setTicked(next);
    saveTicks(chapterId, next, list);
  }
  return {
    isTicked: (place) => ticked.includes(place),
    toggle: (place) =>
      change(ticked.includes(place) ? ticked.filter((one) => one !== place) : [...ticked, place]),
    clear: () => change([]),
    hasTicks: ticked.length > 0,
  };
}
