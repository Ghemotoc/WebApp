/**
 * Tests for the side menu's group numbers (story S1-E11-41, criteria 2 and 6).
 */
import { describe, expect, it } from 'vitest';

import { menuCountsFromAnswer } from './staffMenuCounts';

describe('menuCountsFromAnswer', () => {
  it('adds up the reports, pictures and appeals waiting into the Safety number', () => {
    const counts = menuCountsFromAnswer({
      moderation: { waiting: 24, overdue: 3, pictures: 9, removalOrders: 0 },
      appeals: { open: 4 },
    });
    expect(counts.safety).toEqual({ count: 37, isWarning: false });
  });

  it('adds up teacher checks, data requests, support tickets and the waiting list into People', () => {
    const counts = menuCountsFromAnswer({
      schools: { teacherChecks: 3 },
      dataRequests: { open: 2, overdue: 1 },
      supportTickets: { open: 6 },
      waitlist: { waiting: 5 },
    });
    expect(counts.people).toEqual({ count: 16, isWarning: false });
  });

  it('shows no number for an area the person may not open', () => {
    // Support's answer has no moderation entry, so Safety has nothing to show.
    const counts = menuCountsFromAnswer({ supportTickets: { open: 2 } });
    expect(counts.safety).toBeUndefined();
    expect(counts.people).toEqual({ count: 2, isWarning: false });
  });

  it('leaves out a group where nothing waits', () => {
    const counts = menuCountsFromAnswer({ moderation: { waiting: 0, pictures: 0 } });
    expect(counts).toEqual({});
  });

  it('marks Safety as urgent while a removal order is open', () => {
    const counts = menuCountsFromAnswer({
      moderation: { waiting: 1, pictures: 0, removalOrders: 1 },
    });
    expect(counts.safety).toEqual({ count: 1, isWarning: true });
  });

  it('gives Content, Website and System no number, because their numbers are not work waiting', () => {
    const counts = menuCountsFromAnswer({
      metrics: { signUpsThisWeek: 40 },
      logs: { failedCalls: 2, crashes: 1 },
    });
    expect(counts).toEqual({});
  });

  it('reads a broken answer as nothing waiting', () => {
    expect(menuCountsFromAnswer(null)).toEqual({});
    expect(menuCountsFromAnswer({ moderation: { waiting: 'many' } })).toEqual({});
  });
});
