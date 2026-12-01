/** Unit tests for the Today page's time words (story S1-E11-44). */
import { describe, expect, it } from 'vitest';

import { isOverdue, relativeTime } from './todayTime';

const now = new Date('2026-12-01T10:00:00Z');

describe('relativeTime', () => {
  it('says a deadline three hours away as "in 3 hours"', () => {
    expect(relativeTime(new Date('2026-12-01T13:20:00Z'), now, 'en')).toBe('in 3 hours');
  });

  it('says a wait of two days as "2 days ago"', () => {
    expect(relativeTime(new Date('2026-11-29T09:00:00Z'), now, 'en')).toBe('2 days ago');
  });

  it('says under a minute as "now"', () => {
    expect(relativeTime(new Date('2026-12-01T10:00:20Z'), now, 'en')).toBe('now');
  });

  it('writes Romanian for a Romanian reader', () => {
    expect(relativeTime(new Date('2026-12-01T13:00:00Z'), now, 'ro')).toBe('peste 3 ore');
  });
});

describe('isOverdue', () => {
  it('is true only for a deadline in the past', () => {
    expect(isOverdue(new Date('2026-12-01T09:00:00Z'), now)).toBe(true);
    expect(isOverdue(new Date('2026-12-01T11:00:00Z'), now)).toBe(false);
    expect(isOverdue(null, now)).toBe(false);
  });
});
