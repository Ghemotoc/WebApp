/**
 * Tests for saved list views (story S1-E11-54): which tab is on, and Undo putting a view back.
 */
import { describe, expect, it } from 'vitest';

import { withListViews, withViewRestored } from '../hooks/useSavedViews';

import { viewMatches } from './savedViews';

const urgent = { id: 'v-1', name: 'Urgent', filters: { tier: 'urgent', status: 'open' } };
const mine = { id: 'v-2', name: 'Mine', filters: { claimed: 'mine' } };

describe('viewMatches', () => {
  it('a view is on when every choice agrees', () => {
    expect(viewMatches(urgent, { tier: 'urgent', status: 'open', search: '' })).toBe(true);
  });

  it('a view is off when one choice differs', () => {
    expect(viewMatches(urgent, { tier: 'urgent', status: 'decided' })).toBe(false);
  });

  it('a choice the view never saved counts as empty', () => {
    expect(viewMatches(mine, { claimed: 'mine', tier: 'urgent' })).toBe(false);
    expect(viewMatches(mine, { claimed: 'mine', tier: '' })).toBe(true);
  });
});

describe('saving and Undo', () => {
  it('Undo puts a deleted view back where it was', () => {
    expect(withViewRestored([mine], urgent, 0)).toEqual([urgent, mine]);
  });

  it('a change to the queue keeps the other lists', () => {
    expect(withListViews({ accounts: [mine] }, 'queue', [urgent])).toEqual({
      accounts: [mine],
      queue: [urgent],
    });
  });
});
