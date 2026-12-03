/**
 * shiftNoteMemory: which shift note a staff member has marked Read on this device (story
 * S1-E11-50 criterion 2: "Read" folds the note).
 *
 * Only the newest note is shown, so one note ID per person is enough: a newer note is unread
 * again. Storage can be blocked or empty (a private window); then the note simply shows open.
 * Who calls it: components/today/LatestShiftNote.tsx. What it calls: localStorage.
 */

/** The start of the localStorage key; the user ID follows it. */
export const SHIFT_NOTE_READ_STORAGE_PREFIX = 'staff-shift-note-read:';

/**
 * Reads the ID of the note the person last marked Read.
 *
 * @param userId - the signed-in staff member
 * @returns the note ID, or null when none was marked or storage is blocked
 */
export function readShiftNoteRead(userId: string): string | null {
  try {
    return window.localStorage.getItem(SHIFT_NOTE_READ_STORAGE_PREFIX + userId);
  } catch {
    return null;
  }
}

/**
 * Remembers that the person read a note, or forgets it (shown open again).
 *
 * @param userId - the signed-in staff member
 * @param noteId - the note they read, or null to unfold it again
 */
export function writeShiftNoteRead(userId: string, noteId: string | null): void {
  try {
    const key = SHIFT_NOTE_READ_STORAGE_PREFIX + userId;
    if (noteId === null) window.localStorage.removeItem(key);
    else window.localStorage.setItem(key, noteId);
  } catch {
    // Storage is blocked: the note simply shows open next time.
  }
}
