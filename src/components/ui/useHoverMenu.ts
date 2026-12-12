/**
 * useHoverMenu: lets a menu button open while a mouse rests on it and close soon after the mouse
 * leaves (BUGS, Robert, 12 Dec 2026: "I'd like the nav bar to show the categories under it on
 * hover instead of click"; the top bar's Read, Write, Together and Classes menus).
 *
 * Rules, so the keyboard and touch keep working as before (WCAG 2.1.1, 1.4.13):
 * - Only a mouse opens it by hovering; a finger or pen still taps, and the keyboard still uses
 *   Enter, Space or the down arrow (menuKeyboard).
 * - Opening on hover leaves the focus where it is, so a passing pointer never moves it.
 * - Leaving closes it after a short wait (closeDelayMs), so crossing the 8 px gap between the
 *   button and the menu doesn't shut it.
 * - A click on a hover-opened menu keeps it open (it stays until a click outside, Escape or Tab);
 *   only a menu opened by hover closes when the mouse leaves.
 * Who uses it: MenuButton, when opensOnHover is set. What it calls: React refs and effects only.
 */
import { useEffect, useRef, type MutableRefObject, type PointerEvent } from 'react';

/** How long the menu waits after the mouse leaves before closing, in milliseconds. */
export const closeDelayMs = 150;

/** What the hook needs from the menu's own state (useMenuState). */
interface HoverMenuState {
  isOpen: boolean;
  setIsOpen: (isOpen: boolean) => void;
  focusesOnOpenRef: MutableRefObject<boolean>;
}

/**
 * The pointer handlers for the menu's wrapper and the click rule for its button.
 *
 * @param state - the menu's open state and focus flag
 * @param isOn - whether hovering opens this menu at all
 * @returns onPointerEnter and onPointerLeave for the wrapper, and onButtonClick for the button
 */
export function useHoverMenu(
  { isOpen, setIsOpen, focusesOnOpenRef }: HoverMenuState,
  isOn: boolean,
) {
  const closeTimer = useRef<number | undefined>(undefined);
  const openedByHover = useRef(false);
  // Step 1: a waiting close never fires after the menu is gone.
  useEffect(() => () => window.clearTimeout(closeTimer.current), []);
  // Step 2: once the menu closes in any way, the next opening starts fresh.
  useEffect(() => {
    if (!isOpen) openedByHover.current = false;
  }, [isOpen]);

  const onPointerEnter = (event: PointerEvent<HTMLElement>) => {
    if (!isOn || event.pointerType !== 'mouse') return;
    window.clearTimeout(closeTimer.current);
    if (isOpen) return;
    // Open without moving the focus into the menu.
    openedByHover.current = true;
    focusesOnOpenRef.current = false;
    setIsOpen(true);
  };

  const onPointerLeave = (event: PointerEvent<HTMLElement>) => {
    if (!isOn || event.pointerType !== 'mouse' || !openedByHover.current) return;
    closeTimer.current = window.setTimeout(() => setIsOpen(false), closeDelayMs);
  };

  // A click on the button: a hover-opened menu stays open (now pinned); otherwise it toggles.
  const onButtonClick = () => {
    if (isOn && isOpen && openedByHover.current) {
      openedByHover.current = false;
      return;
    }
    setIsOpen(!isOpen);
  };

  return { onPointerEnter, onPointerLeave, onButtonClick };
}
