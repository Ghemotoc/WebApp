/**
 * What the staff side menu remembers on this device: whether it is folded to a rail, and which
 * groups the person opened or closed (story S1-E11-41, criteria 3 and 4).
 *
 * Who calls it: hooks/useStaffMenuState.ts.
 * Storage: this browser only (localStorage), one small entry per staff account, so two staff
 * sharing a computer each keep their own menu. The key holds the account's user ID; it never
 * leaves the device and is never shown (CLAUDE.md rule 15). Storage can be blocked (private
 * windows), so every read and write is wrapped: the menu then forgets when the page reloads.
 */
import { staffMenuGroups, type StaffMenuGroup } from '../staffAreas';

/** The start of the localStorage key; the user ID follows it. */
export const STAFF_MENU_STORAGE_PREFIX = 'staff-menu:';

/** What is remembered for one staff account. */
export interface StaffMenuMemory {
  /** True when the menu is folded to the rail of icons. */
  isFolded: boolean;
  /** The groups the person opened (true) or closed (false); a group they never touched is absent. */
  groups: Partial<Record<StaffMenuGroup, boolean>>;
}

/** Nothing remembered yet: the full menu, no group choice. */
export const emptyStaffMenuMemory: StaffMenuMemory = { isFolded: false, groups: {} };

/**
 * Keeps only the known groups with a true or false choice, so an old or broken entry can't
 * break the menu.
 *
 * @param value - the parsed "groups" object
 * @returns the clean choices
 */
function cleanGroups(value: unknown): StaffMenuMemory['groups'] {
  if (value === null || typeof value !== 'object') return {};
  const groups: StaffMenuMemory['groups'] = {};
  for (const group of staffMenuGroups) {
    const choice = (value as Record<string, unknown>)[group];
    if (typeof choice === 'boolean') groups[group] = choice;
  }
  return groups;
}

/**
 * Reads what this device remembers for one staff account.
 *
 * @param userId - the staff account's user ID
 * @returns the memory, or the empty memory when nothing valid is stored or storage is blocked
 */
export function readStaffMenuMemory(userId: string): StaffMenuMemory {
  try {
    const stored = window.localStorage.getItem(STAFF_MENU_STORAGE_PREFIX + userId);
    if (stored === null) return emptyStaffMenuMemory;
    const parsed: unknown = JSON.parse(stored);
    if (parsed === null || typeof parsed !== 'object') return emptyStaffMenuMemory;
    const { isFolded, groups } = parsed as Record<string, unknown>;
    return { isFolded: isFolded === true, groups: cleanGroups(groups) };
  } catch {
    return emptyStaffMenuMemory;
  }
}

/**
 * Keeps the menu's state for one staff account on this device.
 *
 * @param userId - the staff account's user ID
 * @param memory - the state to keep
 * @returns true when it was saved; false when storage is unavailable
 */
export function saveStaffMenuMemory(userId: string, memory: StaffMenuMemory): boolean {
  try {
    window.localStorage.setItem(STAFF_MENU_STORAGE_PREFIX + userId, JSON.stringify(memory));
    return true;
  } catch {
    return false;
  }
}
