/**
 * Tests for what the staff side menu remembers on this device (story S1-E11-41, criteria 3 and 4).
 */
import { beforeEach, describe, expect, it, vi } from 'vitest';

import {
  emptyStaffMenuMemory,
  readStaffMenuMemory,
  saveStaffMenuMemory,
  STAFF_MENU_STORAGE_PREFIX,
} from './staffMenuMemory';

describe('staff menu memory', () => {
  beforeEach(() => {
    window.localStorage.clear();
    vi.restoreAllMocks();
  });

  it('starts unfolded with no group choice', () => {
    expect(readStaffMenuMemory('user-a')).toEqual(emptyStaffMenuMemory);
  });

  it('keeps the fold and the group choices for the account that made them', () => {
    saveStaffMenuMemory('user-a', { isFolded: true, groups: { people: true, safety: false } });
    expect(readStaffMenuMemory('user-a')).toEqual({
      isFolded: true,
      groups: { people: true, safety: false },
    });
  });

  it("never shows one staff account another's menu on a shared computer", () => {
    saveStaffMenuMemory('user-a', { isFolded: true, groups: { people: true } });
    expect(readStaffMenuMemory('user-b')).toEqual(emptyStaffMenuMemory);
  });

  it('drops unknown groups and values that are not true or false', () => {
    window.localStorage.setItem(
      `${STAFF_MENU_STORAGE_PREFIX}user-a`,
      JSON.stringify({ isFolded: 'yes', groups: { people: true, nonsense: true, system: 1 } }),
    );
    expect(readStaffMenuMemory('user-a')).toEqual({ isFolded: false, groups: { people: true } });
  });

  it('reads a broken entry as nothing remembered', () => {
    window.localStorage.setItem(`${STAFF_MENU_STORAGE_PREFIX}user-a`, '{not json');
    expect(readStaffMenuMemory('user-a')).toEqual(emptyStaffMenuMemory);
  });

  it('says so when storage is blocked, instead of failing', () => {
    vi.spyOn(Storage.prototype, 'setItem').mockImplementation(() => {
      throw new Error('blocked');
    });
    expect(saveStaffMenuMemory('user-a', emptyStaffMenuMemory)).toBe(false);
  });
});
