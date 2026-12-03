/**
 * isTypingOrInDialog: tells a key pressed while typing (or inside a dialog) from a key pressed on
 * the page, so a page-wide key never fires while someone types (WCAG 2.1.4, character key
 * shortcuts; story S1-E11-45, shared since S1-E11-46).
 *
 * Who calls it: components/list/StaffRowPanel.tsx (Escape closes the side panel) and
 * hooks/useQueueKeys.ts (J, K, C, N and ?). It calls nothing.
 */

/**
 * Says whether a key press happened while someone was typing, so the key belongs to the field (a
 * drop-down closing, a search being cleared, a letter typed) and not to the page.
 *
 * @param target - where the key was pressed
 * @returns true inside a text field, a drop-down, editable text or an open dialog
 */
export function isTypingOrInDialog(target: EventTarget | null): boolean {
  if (!(target instanceof HTMLElement)) return false;
  if (target.closest('input, textarea, select, [contenteditable="true"]') !== null) return true;
  return target.closest('[role="dialog"], [role="alertdialog"], dialog') !== null;
}
