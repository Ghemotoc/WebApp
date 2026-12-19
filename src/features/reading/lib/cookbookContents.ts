/**
 * cookbookContents: the rules behind a cookbook's contents on the story page (COOK-4c, board
 * K05): when a story's chapter list becomes "Recipes" (or "Steps" for a book of how-to guides),
 * and which rows the two filters, Vegetarian and Under 30 min, keep.
 *
 * Board K05's rules: a diet filter reads the ticks each recipe carries, so a recipe with no
 * ticks never shows under it; a vegan recipe is vegetarian too, so it shows under Vegetarian
 * (a builder's reading of the board, noted in docs/decisions.md). Under 30 min keeps a row only
 * when its total time is known and below 30 minutes; a recipe without times never shows under it.
 * Who calls it: recipe/CookbookContents.tsx and StoryPage (isCookbook). What it calls: nothing.
 */
import type { StoryPageChapter } from '../api/storyPage';

/** What the contents heading calls its rows: recipes, or the steps of a how-to book. */
export type CookbookKind = 'recipes' | 'steps';

/** The two filters above the contents (board K05). */
export interface CookbookFilters {
  vegetarian: boolean;
  under30: boolean;
}

/** The filters as the page opens: both off. */
export const NO_COOKBOOK_FILTERS: CookbookFilters = { vegetarian: false, under30: false };

/** A row's time must be below this many minutes to show under "Under 30 min". */
const QUICK_MINUTES = 30;

/** True for a chapter written in one of the cookbook layouts (COOK-1). */
export function isLaidOutChapter(chapter: StoryPageChapter): boolean {
  return chapter.layout === 'recipe' || chapter.layout === 'how_to';
}

/**
 * Whether the story page shows the cookbook contents, and what they call their rows.
 *
 * @param chapters - the chapters the story page lists
 * @returns 'recipes' when any chapter is a recipe, 'steps' when the laid-out chapters are all
 *   how-to guides, or null for an ordinary story
 */
export function cookbookKind(chapters: StoryPageChapter[]): CookbookKind | null {
  if (chapters.some((chapter) => chapter.layout === 'recipe')) return 'recipes';
  if (chapters.some((chapter) => chapter.layout === 'how_to')) return 'steps';
  return null;
}

/** True for a recipe that carries the vegetarian or the vegan tick. */
function isVegetarian(chapter: StoryPageChapter): boolean {
  const diet = chapter.layoutSummary?.diet ?? [];
  return diet.includes('vegetarian') || diet.includes('vegan');
}

/** True for a laid-out chapter whose known total time is under 30 minutes. */
function isQuick(chapter: StoryPageChapter): boolean {
  const minutes = chapter.layoutSummary?.totalMinutes ?? null;
  return minutes !== null && minutes < QUICK_MINUTES;
}

/**
 * The rows the contents show with these filters on.
 *
 * @param chapters - the chapters the story page lists, in order
 * @param filters - which filters are on
 * @returns every chapter while no filter is on; otherwise only the laid-out chapters that pass
 *   every filter that is on (an introduction in prose never passes a filter)
 */
export function filterCookbookRows(
  chapters: StoryPageChapter[],
  filters: CookbookFilters,
): StoryPageChapter[] {
  if (!filters.vegetarian && !filters.under30) return chapters;
  return chapters.filter((chapter) => {
    if (!isLaidOutChapter(chapter)) return false;
    if (filters.vegetarian && !isVegetarian(chapter)) return false;
    if (filters.under30 && !isQuick(chapter)) return false;
    return true;
  });
}
