/**
 * menuKeyboard: the keyboard and open-state rules every WAI-ARIA menu button on the site shares
 * (MoreMenu since bundle 5, board D03; MenuButton since NEWLOOK-2 for the top bar's visitor menus
 * and the language menus).
 *
 * Enter, Space or the down arrow opens a menu on its first item; the arrow keys, Home and End move
 * between items; Escape closes it and puts focus back on its button; Tab or a press outside closes
 * it. Items are anything with a role starting "menuitem" (menuitem, menuitemradio).
 * Who uses it: MoreMenu and MenuButton. What it calls: React state and effects only.
 */
import { useEffect, useRef, useState, type KeyboardEvent } from 'react';

/** Every item a menu can hold: plain items and the ticked ones of a choice (the language menu). */
const itemSelector = '[role="menuitem"], [role="menuitemradio"]';

/**
 * The menu's items a person can see: an item hidden at this width is skipped.
 *
 * @param menu - the open menu
 * @returns the shown items, top to bottom
 */
export function shownMenuItems(menu: HTMLElement | null): HTMLElement[] {
  const items = [...(menu?.querySelectorAll<HTMLElement>(itemSelector) ?? [])];
  return items.filter((item) => item.getClientRects().length > 0);
}

/**
 * Moves focus between the menu's items with the arrow keys, Home and End.
 *
 * @param event - the key press inside the menu
 * @param menu - the open menu
 */
export function moveMenuFocus(event: KeyboardEvent<HTMLElement>, menu: HTMLElement | null) {
  const items = shownMenuItems(menu);
  const current = items.indexOf(event.target as HTMLElement);
  const lastIndex = items.length - 1;
  const nextIndexByKey: Record<string, number> = {
    ArrowDown: current === lastIndex ? 0 : current + 1,
    ArrowUp: current <= 0 ? lastIndex : current - 1,
    Home: 0,
    End: lastIndex,
  };
  const next = nextIndexByKey[event.key];
  if (next === undefined) return;
  event.preventDefault();
  // preventScroll: the menu sits in the sticky top bar, inside the page's scroll-padding-top, so a
  // plain focus() made the browser scroll the page up to "show" it (BUGS, Robert, 12 Dec 2026).
  items[next]?.focus({ preventScroll: true });
}

/** The document event a menu sends as it opens, so any other open menu closes (one at a time). */
const menuOpenedEvent = 'ghemotoc:menu-opened';

/**
 * The open state: closes on a press outside or when another menu opens, and focuses the first
 * item (or the ticked one) when the menu opens, unless it opened because a mouse rested on it (`focusesOnOpenRef` set to false
 * by MenuButton's hover), so a passing pointer never pulls the focus away.
 *
 * @returns whether it is open, the setter, the refs for the wrapper and the menu, and the flag
 *   that says whether the next opening moves the focus into the menu
 */
export function useMenuState() {
  const [isOpen, setIsOpen] = useState(false);
  const wrapperRef = useRef<HTMLDivElement>(null);
  const menuRef = useRef<HTMLDivElement>(null);
  const focusesOnOpenRef = useRef(true);
  useEffect(() => {
    if (!isOpen) return undefined;
    // Step 1: focus the ticked item of a choice, or else the first item, so the arrow keys work.
    // preventScroll keeps the page where it is (the top bar sits inside scroll-padding-top).
    if (focusesOnOpenRef.current) {
      const items = shownMenuItems(menuRef.current);
      const ticked = items.find((item) => item.getAttribute('aria-checked') === 'true');
      (ticked ?? items[0])?.focus({ preventScroll: true });
    }
    focusesOnOpenRef.current = true;
    // Step 2: a press anywhere outside the menu and its button closes it.
    const closeOutside = (event: PointerEvent) => {
      if (!wrapperRef.current?.contains(event.target as Node)) setIsOpen(false);
    };
    document.addEventListener('pointerdown', closeOutside);
    // Step 3: only one menu is open at a time (BUGS, Robert, 12 Dec 2026: a clicked Together menu
    // stayed open while hovering Classes opened a second one over it). Say this menu opened, and
    // close it when another one says the same.
    const wrapper = wrapperRef.current;
    document.dispatchEvent(new CustomEvent(menuOpenedEvent, { detail: wrapper }));
    const closeWhenAnotherOpens = (event: Event) => {
      if ((event as CustomEvent<HTMLElement | null>).detail !== wrapper) setIsOpen(false);
    };
    document.addEventListener(menuOpenedEvent, closeWhenAnotherOpens);
    return () => {
      document.removeEventListener('pointerdown', closeOutside);
      document.removeEventListener(menuOpenedEvent, closeWhenAnotherOpens);
    };
  }, [isOpen]);
  return { isOpen, setIsOpen, wrapperRef, menuRef, focusesOnOpenRef };
}
