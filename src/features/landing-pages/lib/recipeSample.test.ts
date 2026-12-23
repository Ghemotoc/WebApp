/**
 * Tests for recipeSample (S1-E11-99): how the recipe blocks' lines are read.
 * Calls: parseSampleIngredients, parseSampleSteps and parseGuideParts.
 */
import { describe, expect, it } from 'vitest';

import { parseGuideParts, parseSampleIngredients, parseSampleSteps } from './recipeSample';

describe('the recipe blocks’ lines', () => {
  it('reads an amount with its unit, whole things without one, and salt without an amount', () => {
    expect(parseSampleIngredients('300 | g | beans\n2 | | onions\n | to_taste | salt')).toEqual([
      { item: 'beans', quantity: 300, unit: 'g' },
      { item: 'onions', quantity: 2 },
      { item: 'salt', unit: 'to_taste' },
    ]);
  });

  it('leaves out a line without an ingredient', () => {
    expect(parseSampleIngredients('300 | g |\n2 | | onions')).toHaveLength(1);
  });

  it('reads the timers and the step the cook view opens with', () => {
    expect(parseSampleSteps('Soak.\nBoil. | 10\nStir. | | start')).toEqual({
      steps: [{ text: 'Soak.' }, { text: 'Boil.', timer_minutes: 10 }, { text: 'Stir.' }],
      start: 2,
    });
    expect(parseSampleSteps('Soak.\nBoil.').start).toBe(0);
  });

  it('reads what a guide needs', () => {
    expect(parseGuideParts('Tools | Screwdriver\n| nameless')).toEqual([
      { name: 'Tools', words: 'Screwdriver' },
    ]);
  });
});
