/**
 * Tests for reading a contents row's facts from the story page's chapter list (COOK-4c):
 * anything the database sends that doesn't fit is left out rather than shown wrong.
 */
import { describe, expect, it } from 'vitest';

import { layoutSummaryFrom } from './layoutSummary';

describe('layoutSummaryFrom', () => {
  it('reads a recipe summary', () => {
    expect(layoutSummaryFrom({ total_minutes: 45, diet: ['vegetarian'] })).toEqual({
      totalMinutes: 45,
      diet: ['vegetarian'],
      difficulty: null,
    });
  });

  it('reads a guide summary', () => {
    expect(layoutSummaryFrom({ total_minutes: 120, difficulty: 'easy' })).toEqual({
      totalMinutes: 120,
      diet: [],
      difficulty: 'easy',
    });
  });

  it('drops unknown diets, a wrong difficulty and a time that is not a number', () => {
    expect(
      layoutSummaryFrom({ total_minutes: '45', diet: ['keto', 'vegan'], difficulty: 'expert' }),
    ).toEqual({ totalMinutes: null, diet: ['vegan'], difficulty: null });
  });

  it('gives null for prose, poems and plays', () => {
    expect(layoutSummaryFrom(null)).toBeNull();
    expect(layoutSummaryFrom([1, 2])).toBeNull();
  });
});
