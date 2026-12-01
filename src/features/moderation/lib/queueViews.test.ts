/**
 * Tests for the Report queue's views (story S1-E11-54).
 */
import { describe, expect, it } from 'vitest';

import { defaultQueueFilters } from '../api/moderationQueue';

import { queueFiltersFromView, queueFiltersToView, sharedQueueViews } from './queueViews';

describe('queue views', () => {
  it('Open and Claimed by me are the shared views, in that order', () => {
    const shared = sharedQueueViews({ open: 'Open', claimedByMe: 'Claimed by me' });
    expect(shared.map((view) => view.name)).toEqual(['Open', 'Claimed by me']);
    expect(shared[1]?.filters.claimed).toBe('mine');
    expect(shared[0]?.filters.status).toBe('open');
  });

  it('a saved view comes back as the same filters', () => {
    const filters = { ...defaultQueueFilters, tier: 'same_day' as const, search: 'R-12' };
    expect(queueFiltersFromView(queueFiltersToView(filters))).toEqual(filters);
  });

  it('a choice the queue no longer offers falls back to any', () => {
    expect(queueFiltersFromView({ tier: 'galactic', status: 'open' }).tier).toBe('');
  });
});
