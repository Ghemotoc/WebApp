/** Which versions can come back in a recipe or a how-to guide (S1-E3-18). */
import { describe, expect, it } from 'vitest';

import { lacksBoxes } from './versionBoxes';

describe('lacksBoxes', () => {
  it('lets a recipe take back a recipe, and a guide a guide', () => {
    expect(lacksBoxes({ ingredients: [], steps: [] }, 'recipe')).toBe(false);
    expect(lacksBoxes({ materials: [], steps: [] }, 'how_to')).toBe(false);
  });

  it('stops a version kept before the boxes were', () => {
    expect(lacksBoxes(null, 'recipe')).toBe(true);
    expect(lacksBoxes(undefined, 'how_to')).toBe(true);
  });

  it('stops the boxes of the other layout', () => {
    expect(lacksBoxes({ materials: [] }, 'recipe')).toBe(true);
    expect(lacksBoxes({ ingredients: [] }, 'how_to')).toBe(true);
  });

  it('never stops a written chapter, whose words are enough', () => {
    expect(lacksBoxes(null, 'prose')).toBe(false);
    expect(lacksBoxes(null, 'poem')).toBe(false);
  });
});
