/**
 * Tests for leftOutLabels (user story 1.5, board A05-ReadList).
 */
import { describe, expect, it } from 'vitest';

import { toggledLabels } from './leftOutLabels';

describe('toggledLabels', () => {
  it("adds a pressed label in the form's order, whatever order they were pressed in", () => {
    expect(toggledLabels(['drugs'], 'nudity', true)).toEqual(['nudity', 'drugs']);
  });

  it('takes a label away when its chip is pressed again', () => {
    expect(toggledLabels(['nudity', 'drugs'], 'nudity', false)).toEqual(['drugs']);
  });

  it('keeps nothing when the last label is taken away', () => {
    expect(toggledLabels(['self_harm'], 'self_harm', false)).toEqual([]);
  });
});
