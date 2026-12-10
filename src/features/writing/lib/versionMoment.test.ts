/**
 * Tests for versionMoment (NEWLOOK-7b, board D20): History's "Today, 14:12" and the rest.
 */
import { describe, expect, it } from 'vitest';

import { versionMoment } from './versionMoment';

/** Sunday 6 December 2026, 15:00 on the test's clock. */
const now = new Date(2026, 11, 6, 15, 0);

/** A moment on the test's clock ("2026-12-06 14:12"), as the database would send it. */
function at(local: string): string {
  const [date = '', time = ''] = local.split(' ');
  const [year = 0, month = 1, day = 1] = date.split('-').map(Number);
  const [hour = 0, minute = 0] = time.split(':').map(Number);
  return new Date(year, month - 1, day, hour, minute).toISOString();
}

describe('versionMoment', () => {
  it('writes today and yesterday in words, with a capital and the time', () => {
    expect(versionMoment(at('2026-12-06 14:12'), 'en', now)).toBe('Today, 14:12');
    expect(versionMoment(at('2026-12-05 21:40'), 'en', now)).toBe('Yesterday, 21:40');
  });

  it('writes the weekday within the last week', () => {
    expect(versionMoment(at('2026-12-02 18:05'), 'en', now)).toBe('Wednesday, 18:05');
  });

  it('writes the date for older versions, and the year only when it is not this one', () => {
    expect(versionMoment(at('2026-10-14 20:30'), 'en', now)).toBe('14 October, 20:30');
    expect(versionMoment(at('2025-12-20 09:00'), 'en', now)).toBe('20 December 2025, 09:00');
  });

  it('writes the Romanian words with a capital', () => {
    expect(versionMoment(at('2026-12-06 14:12'), 'ro', now)).toBe('Azi, 14:12');
    expect(versionMoment(at('2026-12-02 18:05'), 'ro', now)).toBe('Miercuri, 18:05');
  });
});
