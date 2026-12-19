/**
 * layoutSummary: the few facts a cookbook's contents row shows about a recipe or a how-to
 * (COOK-4c, board K05), read from the story page's chapter list (layout_fields_summary() in the
 * database): the total time in minutes, a recipe's diet ticks and a guide's difficulty.
 *
 * The database sends plain JSON, so every value is checked here: anything unexpected is left
 * out rather than shown wrong.
 * Who calls it: api/storyPage.ts (chapterFrom). What it calls: nothing.
 */

/** The diets a recipe can tick (COOK-1, clean_layout_fields()). */
export const RECIPE_DIETS = ['vegetarian', 'vegan', 'gluten_free'] as const;
export type RecipeDiet = (typeof RECIPE_DIETS)[number];

/** The difficulties a guide can carry (COOK-1). */
export const HOW_TO_DIFFICULTIES = ['easy', 'some_practice', 'advanced'] as const;
export type HowToDifficulty = (typeof HOW_TO_DIFFICULTIES)[number];

/** A contents row's facts; a missing fact is null (or an empty diet list). */
export interface LayoutSummary {
  totalMinutes: number | null;
  diet: RecipeDiet[];
  difficulty: HowToDifficulty | null;
}

/** True for a value in the list. */
function isOneOf<T extends string>(list: readonly T[], value: unknown): value is T {
  return typeof value === 'string' && (list as readonly string[]).includes(value);
}

/**
 * Reads layout_summary from the chapter list.
 *
 * @param value - the chapter's layout_summary as sent (null for prose, poems and plays)
 * @returns the summary, or null when there is none
 */
export function layoutSummaryFrom(value: unknown): LayoutSummary | null {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) return null;
  const record = value as Record<string, unknown>;
  const minutes = record.total_minutes;
  const diet = Array.isArray(record.diet) ? record.diet : [];
  return {
    totalMinutes:
      typeof minutes === 'number' && Number.isFinite(minutes) && minutes >= 0 ? minutes : null,
    diet: diet.filter((one): one is RecipeDiet => isOneOf(RECIPE_DIETS, one)),
    difficulty: isOneOf(HOW_TO_DIFFICULTIES, record.difficulty) ? record.difficulty : null,
  };
}
