/**
 * Whether the Numbers box on the Today page is open, remembered on this device per staff account
 * (story S1-E11-44: "closed by default, remembered").
 *
 * Who calls it: components/today/TodayNumbersBox.tsx.
 * Storage: this browser only (localStorage). The key holds the account's user ID, which never
 * leaves the device and is never shown (CLAUDE.md rule 15). Storage can be blocked (private
 * windows), so every read and write is wrapped: the box then starts closed on each visit.
 */

/** The start of the localStorage key; the user ID follows it. */
export const TODAY_NUMBERS_STORAGE_PREFIX = 'staff-today-numbers:';

/**
 * Reads whether the box was left open.
 *
 * @param userId - the staff account's user ID
 * @returns true only when the person opened it last time
 */
export function readNumbersOpen(userId: string): boolean {
  try {
    return window.localStorage.getItem(TODAY_NUMBERS_STORAGE_PREFIX + userId) === 'open';
  } catch {
    return false;
  }
}

/**
 * Remembers whether the box is open.
 *
 * @param userId - the staff account's user ID
 * @param isOpen - true when the person opened it
 */
export function writeNumbersOpen(userId: string, isOpen: boolean): void {
  try {
    const key = TODAY_NUMBERS_STORAGE_PREFIX + userId;
    if (isOpen) window.localStorage.setItem(key, 'open');
    else window.localStorage.removeItem(key);
  } catch {
    // Storage is blocked: the box simply starts closed next time.
  }
}
