/**
 * cookbookFixtures: chapters of a small cookbook for the COOK-4c tests (board K05's sample
 * rows), shared by lib/cookbookContents.test.ts, recipe/CookbookContents.test.tsx and
 * components/StoryHeroActions.test.tsx (COOK-4d).
 * Who uses it: those tests only. What it calls: nothing.
 */
import type { StoryPageChapter } from '../api/storyPage';
import type { LayoutSummary } from './layoutSummary';

/**
 * One published chapter of the cookbook.
 *
 * @param number - its number
 * @param title - its title
 * @param layout - recipe, how_to or prose
 * @param summary - its contents facts (null for prose)
 * @returns the chapter as the story page lists it
 */
export function cookbookChapter(
  number: number,
  title: string,
  layout: string,
  summary: LayoutSummary | null,
): StoryPageChapter {
  return {
    code: `c${number}`,
    number,
    kind: 'chapter',
    kindNumber: number,
    title,
    status: 'published',
    publishedAt: '2026-12-01T09:00:00Z',
    editedAt: null,
    wordCount: 600,
    isTranslated: true,
    layout,
    layoutSummary: summary,
  };
}

/** The Sunday Kitchen: an introduction in prose, then four recipes. */
export const sundayKitchen: StoryPageChapter[] = [
  cookbookChapter(1, 'Before we cook', 'prose', null),
  cookbookChapter(2, 'Sour cherry jam', 'recipe', {
    totalMinutes: 80,
    diet: ['vegan', 'gluten_free'],
    difficulty: null,
  }),
  cookbookChapter(3, 'Polenta with cheese', 'recipe', {
    totalMinutes: 25,
    diet: ['vegetarian', 'gluten_free'],
    difficulty: null,
  }),
  cookbookChapter(4, 'Cabbage rolls', 'recipe', { totalMinutes: 180, diet: [], difficulty: null }),
  cookbookChapter(5, 'Quick pickles', 'recipe', { totalMinutes: null, diet: [], difficulty: null }),
];
