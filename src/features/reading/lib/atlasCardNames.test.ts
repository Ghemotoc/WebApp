/**
 * Tests for atlasCardNames (S1-E20-13): which names a Story Atlas card shows.
 *
 * Who runs it: `npm test`. What it calls: namesInArea.
 */
import { describe, expect, it } from 'vitest';

import type { PublicPlan } from '@/features/atlas/api/publicPlan';

import { namesInArea } from './atlasCardNames';

/** A plan with two characters and three world entries in two sections. */
const plan = {
  cast: { characters: [{ name: 'Ana' }, { name: 'Teo' }] },
  sections: [
    { entries: [{ title: 'The mine' }, { title: 'The lift' }] },
    { entries: [{ title: 'The lamp' }] },
  ],
} as unknown as PublicPlan;

describe('the names on a Story Atlas card', () => {
  it('are the characters, in the plan’s order', () => {
    expect(namesInArea(plan, 'characters')).toEqual(['Ana', 'Teo']);
  });

  it('are the world’s entries from every section', () => {
    expect(namesInArea(plan, 'bible')).toEqual(['The mine', 'The lift', 'The lamp']);
  });

  it('are left out where a part holds no list of names', () => {
    expect(namesInArea(plan, 'relationship_map')).toEqual([]);
    expect(namesInArea(plan, 'family_tree')).toEqual([]);
    expect(namesInArea(plan, 'timeline')).toEqual([]);
  });
});
