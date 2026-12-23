/**
 * Tests for how long a first piece has waited (story S1-E15-08).
 */
import { describe, expect, it } from 'vitest';

import { waitedSince } from './waitedSince';

const now = new Date('2026-12-23T12:00:00Z');

describe('how long a first piece has waited', () => {
  it('counts in days after a week too', () => {
    expect(waitedSince('2026-12-11T10:00:00Z', 'en', now)).toBe('12 days ago');
    expect(waitedSince('2026-12-11T10:00:00Z', 'ro', now)).toBe('acum 12 zile');
  });

  it('counts in hours on the first day', () => {
    expect(waitedSince('2026-12-23T07:00:00Z', 'en', now)).toBe('5 hours ago');
  });
});
