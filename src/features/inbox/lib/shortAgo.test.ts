/**
 * Tests for the Inbox's short times (NEWLOOK-9a).
 */
import { describe, expect, it } from 'vitest';

import { shortAgo } from './shortAgo';

const now = new Date('2026-12-10T12:00:00Z');

describe('shortAgo', () => {
  it('says minutes, hours and days in the largest unit reached', () => {
    expect(shortAgo('2026-12-10T11:58:00Z', 'en', now)).toBe('2 min');
    expect(shortAgo('2026-12-10T09:00:00Z', 'en', now)).toMatch(/^3 hr/);
    expect(shortAgo('2026-12-08T12:00:00Z', 'en', now)).toBe('2 days');
  });

  it('never says zero', () => {
    expect(shortAgo('2026-12-10T11:59:40Z', 'en', now)).toBe('1 min');
  });
});
