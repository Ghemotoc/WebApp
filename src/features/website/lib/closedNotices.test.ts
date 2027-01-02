/**
 * Tests for closedNotices (S1-E11-10 criterion 6; Robert, 1 Jan 2027): a closed notice stays closed
 * on the device, a newer one shows, and a browser that refuses storage breaks nothing.
 */
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { isNoticeClosed, rememberNoticeClosed } from './closedNotices';

describe('closedNotices', () => {
  beforeEach(() => localStorage.clear());
  afterEach(() => vi.restoreAllMocks());

  it('keeps a closed notice closed when the tab is gone', () => {
    rememberNoticeClosed('privacy:2026-12-22');
    // A new tab starts with an empty session storage and the same local storage.
    sessionStorage.clear();
    expect(isNoticeClosed('privacy:2026-12-22')).toBe(true);
  });

  it('shows a later notice, also when it has the same name', () => {
    rememberNoticeClosed('privacy:2026-12-22');
    expect(isNoticeClosed('privacy:2027-01-04')).toBe(false);
  });

  it('keeps the newest 50 and each one once', () => {
    for (let number = 1; number <= 51; number += 1) rememberNoticeClosed(`notice-${number}`);
    rememberNoticeClosed('notice-51');
    expect(isNoticeClosed('notice-1')).toBe(false);
    expect(isNoticeClosed('notice-2')).toBe(true);
    expect(JSON.parse(localStorage.getItem('closed-notices') ?? '[]')).toHaveLength(50);
  });

  it('breaks nothing when the saved list is damaged or storage refuses', () => {
    localStorage.setItem('closed-notices', '{not a list');
    expect(isNoticeClosed('privacy:2026-12-22')).toBe(false);
    vi.spyOn(Storage.prototype, 'setItem').mockImplementation(() => {
      throw new Error('storage is off');
    });
    expect(() => rememberNoticeClosed('privacy:2026-12-22')).not.toThrow();
  });
});
