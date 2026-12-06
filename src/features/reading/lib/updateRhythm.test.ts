/** Tests for updateRhythm (NEWLOOK-5a, board B01's "Updates: Fridays"). */
import { describe, expect, it } from 'vitest';

import { updateWeekday } from './updateRhythm';

describe('updateWeekday', () => {
  it('finds Friday when three of the last four chapters came out on a Friday', () => {
    const dates = [
      '2026-11-13T09:00:00Z',
      '2026-11-20T09:00:00Z',
      '2026-11-24T09:00:00Z',
      '2026-11-27T09:00:00Z',
    ];
    expect(updateWeekday(dates)).toBe(5);
  });

  it('reads the day in Romanian time, so 23:30 UTC on Thursday is a Friday', () => {
    const dates = ['2026-11-12T23:30:00Z', '2026-11-19T23:30:00Z', '2026-11-26T23:30:00Z'];
    expect(updateWeekday(dates)).toBe(5);
  });

  it('says nothing when the chapters came out on different days', () => {
    const dates = ['2026-11-23T09:00:00Z', '2026-11-25T09:00:00Z', '2026-11-27T09:00:00Z'];
    expect(updateWeekday(dates)).toBeNull();
  });

  it('says nothing for a story with fewer than three chapters', () => {
    expect(updateWeekday(['2026-11-27T09:00:00Z', '2026-11-20T09:00:00Z'])).toBeNull();
  });

  it('looks only at the latest four chapters', () => {
    const dates = [
      '2026-10-02T09:00:00Z',
      '2026-10-09T09:00:00Z',
      '2026-10-16T09:00:00Z',
      '2026-11-23T09:00:00Z',
      '2026-11-24T09:00:00Z',
      '2026-11-25T09:00:00Z',
      '2026-11-26T09:00:00Z',
    ];
    expect(updateWeekday(dates)).toBeNull();
  });
});
