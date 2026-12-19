/**
 * Tests for the cookbook contents rules (COOK-4c, board K05): when a story's chapter list turns
 * into "Recipes" or "Steps", and what the Vegetarian and Under 30 min filters keep.
 */
import { describe, expect, it } from 'vitest';

import { cookbookChapter, sundayKitchen } from './cookbookFixtures';
import { cookbookKind, filterCookbookRows, NO_COOKBOOK_FILTERS } from './cookbookContents';

/** The titles of a list of chapters, to compare in one line. */
function titles(chapters: { title: string }[]): string[] {
  return chapters.map((chapter) => chapter.title);
}

describe('cookbookKind', () => {
  it('calls a book with any recipe a cookbook of recipes', () => {
    expect(cookbookKind(sundayKitchen)).toBe('recipes');
  });

  it('calls a book of how-to guides "steps"', () => {
    const guide = cookbookChapter(1, 'A stool', 'how_to', {
      totalMinutes: 120,
      diet: [],
      difficulty: 'easy',
    });
    expect(cookbookKind([guide])).toBe('steps');
  });

  it('leaves an ordinary story alone', () => {
    expect(cookbookKind([cookbookChapter(1, 'The storm', 'prose', null)])).toBeNull();
  });
});

describe('filterCookbookRows', () => {
  it('keeps every chapter, the introduction included, while no filter is on', () => {
    expect(filterCookbookRows(sundayKitchen, NO_COOKBOOK_FILTERS)).toBe(sundayKitchen);
  });

  it('counts a vegan recipe as vegetarian and never shows a recipe without ticks', () => {
    const rows = filterCookbookRows(sundayKitchen, { vegetarian: true, under30: false });
    expect(titles(rows)).toEqual(['Sour cherry jam', 'Polenta with cheese']);
  });

  it('keeps only recipes with a known total under 30 minutes', () => {
    const rows = filterCookbookRows(sundayKitchen, { vegetarian: false, under30: true });
    expect(titles(rows)).toEqual(['Polenta with cheese']);
  });

  it('needs every filter that is on', () => {
    const rows = filterCookbookRows(sundayKitchen, { vegetarian: true, under30: true });
    expect(titles(rows)).toEqual(['Polenta with cheese']);
  });
});
