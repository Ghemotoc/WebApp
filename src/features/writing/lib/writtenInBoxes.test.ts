/**
 * Tests for writtenInBoxes: which words of a recipe's or a how-to's boxes count as written
 * (S1-E3-30). Run with: npm test.
 */
import { describe, expect, it } from 'vitest';

import { writtenInBoxes } from './writtenInBoxes';

describe('writtenInBoxes', () => {
  it('reads what the writer typed and leaves out amounts, units, ticks and pictures', () => {
    const recipe = {
      serves: { amount: 4, unit: 'plates' },
      prep_minutes: 30,
      ingredients: [
        { heading: 'For the dough' },
        { quantity: 500, unit: 'g', item: 'floury potatoes', note: 'boiled' },
      ],
      steps: [{ text: 'Mash them.', timer_minutes: 5, picture: { path: 'a/b.jpg', alt: 'A pan' } }],
      tips: ['Keep them warm.'],
      allergens: ['gluten'],
      diet: ['vegetarian'],
      story_behind: 'My aunt made these.',
    };
    expect(writtenInBoxes(recipe).split('\n')).toEqual([
      'For the dough',
      'floury potatoes',
      'boiled',
      'Mash them.',
      'Keep them warm.',
      'My aunt made these.',
    ]);
  });

  it('is empty for empty boxes', () => {
    expect(writtenInBoxes({ ingredients: [], steps: [], tips: [] })).toBe('');
    expect(writtenInBoxes(null)).toBe('');
  });
});
