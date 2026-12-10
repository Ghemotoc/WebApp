/** Tests for sentAgo(): the "2 minutes ago" words on the Finish account page (DOB-1b). */
import { describe, expect, it } from 'vitest';

import { sentAgo } from './sentAgo';

const now = new Date('2027-02-05T12:00:00Z');

describe('sentAgo', () => {
  it('says minutes in English and in Romanian', () => {
    expect(sentAgo('2027-02-05T11:58:00Z', now, 'en')).toBe('2 minutes ago');
    expect(sentAgo('2027-02-05T11:58:00Z', now, 'ro')).toBe('acum 2 minute');
  });

  it('says "now" for under a minute, and the largest unit beyond', () => {
    expect(sentAgo('2027-02-05T11:59:40Z', now, 'en')).toBe('now');
    expect(sentAgo('2027-02-04T09:00:00Z', now, 'en')).toBe('yesterday');
  });
});
