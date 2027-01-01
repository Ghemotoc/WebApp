/**
 * Tests for publicCounts (S1-E20-02): readers see a count from the first one, a forum's from
 * five threads on. Who runs it: `npm test`.
 */
import { describe, expect, it } from 'vitest';

import { forumShowsCounts, hasSome } from './publicCounts';

describe('the counts readers see', () => {
  it('leaves out zero and a number that is not known', () => {
    expect([0, null, undefined].map(hasSome)).toEqual([false, false, false]);
  });

  it('shows from the first one', () => {
    expect(hasSome(1)).toBe(true);
  });

  it('shows a forum count from five threads on', () => {
    expect([0, 4, 5, 300].map(forumShowsCounts)).toEqual([false, false, true, true]);
  });
});
