/**
 * Tests for planGroups.ts: the three shelves of /plan (board E20, NEWLOOK-8a).
 */
import { describe, expect, it } from 'vitest';

import type { WritingStatus } from '../api/storyPlans';

import { groupPlans, planGroupOf } from './planGroups';

/** A plan reduced to what the grouping reads. */
interface Item {
  slug: string;
  status: WritingStatus;
}

const statusOf = (item: Item) => item.status;

describe('planGroupOf', () => {
  it('puts planning, drafting, revising and editing in progress', () => {
    for (const status of ['planning', 'drafting', 'revising', 'editing'] as const) {
      expect(planGroupOf(status)).toBe('inProgress');
    }
  });

  it('gives finished and on-hold plans their own shelves', () => {
    expect(planGroupOf('finished')).toBe('finished');
    expect(planGroupOf('on_hold')).toBe('onHold');
  });
});

describe('groupPlans', () => {
  it('keeps the newest edit first inside each shelf and the shelves in the board order', () => {
    const items: Item[] = [
      { slug: 'lantern', status: 'on_hold' },
      { slug: 'salt-mine', status: 'drafting' },
      { slug: 'attic', status: 'finished' },
      { slug: 'lake', status: 'planning' },
    ];
    expect(groupPlans(items, statusOf)).toEqual([
      { kind: 'inProgress', items: [items[1], items[3]] },
      { kind: 'finished', items: [items[2]] },
      { kind: 'onHold', items: [items[0]] },
    ]);
  });

  it('draws no shelf that has no plans', () => {
    const groups = groupPlans([{ slug: 'attic', status: 'finished' }], statusOf);
    expect(groups.map((group) => group.kind)).toEqual(['finished']);
  });

  it('draws nothing for a writer with no plans', () => {
    expect(groupPlans([], statusOf)).toEqual([]);
  });
});
