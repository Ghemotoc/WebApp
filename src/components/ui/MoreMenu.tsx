/**
 * MoreMenu: a round "…" button that opens a short menu of actions for one row (bundle 5, board
 * D03: "More for chapter 11" with Rename, Preview, Schedule or Unpublish, Copy link and Delete).
 *
 * A WAI-ARIA menu button, as BoardCardMenu on the chapter board: Enter, Space or the down arrow
 * opens the menu on its first item; the arrow keys, Home and End move between items; Escape
 * closes it and puts focus back on the button; Tab or a click outside closes it. An item is a
 * button (it runs its action) or a link (it opens its address). A danger item (Delete) is drawn in
 * the danger ink and keeps its word, so colour is never the only sign (DoD; user story 5.3).
 * An item can be for phones only (Earlier and Later on the Chapters page sit in More under 600
 * px); it is hidden from 600 px, and the arrow keys skip what is hidden.
 * Who uses it: ChapterRowActions and the import's ReviewRow. What it calls: the actions it is given, and menuKeyboard for the
 * keys and the open state it shares with MenuButton.
 */
import { useId, useRef, type ReactNode, type RefObject } from 'react';
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { cn } from '@/lib/utils';

import { moveMenuFocus, useMenuState } from './menuKeyboard';

/** One entry in the menu: a button with its action, or a link with its address. */
export interface MoreMenuItem {
  key: string;
  label: string;
  /** A small icon before the words (the import's review, S1-E3-31). */
  icon?: ReactNode;
  /** What a press does; left out for a link. */
  onSelect?: () => void;
  /** Where a link goes; left out for a button. */
  to?: string;
  /** True for Delete: the danger ink, last in the list. */
  isDanger?: boolean;
  /** True for an item shown only under 600 px (it has a button of its own on wider screens). */
  onlyOnPhones?: boolean;
}

/** What the menu needs. */
export interface MoreMenuProps {
  /** The button's and the menu's name ("More for chapter 11"). */
  label: string;
  items: MoreMenuItem[];
  /** The "…" button's ref, when the caller puts focus back on it (after a rename). */
  triggerRef?: RefObject<HTMLButtonElement | null>;
  /** The "…" button's classes, when a board draws it another way (the Chapters page's 36 px box). */
  triggerClassName?: string;
}

/** The classes every item shares; a danger item swaps the ink. */
function itemClassName(item: MoreMenuItem) {
  return cn(
    'flex min-h-11 w-full items-center gap-3 rounded-field px-3 text-left type-body no-underline hover:bg-tint',
    item.isDanger === true ? 'text-destructive' : 'text-ink-heading',
    item.onlyOnPhones === true && 'sm:hidden',
  );
}

/** One item: a link that closes the menu, or a button that closes it and runs its action. */
function MenuEntry({ item, onDone }: { item: MoreMenuItem; onDone: () => void }) {
  if (item.to !== undefined) {
    return (
      <Link
        to={item.to}
        role="menuitem"
        tabIndex={-1}
        className={itemClassName(item)}
        onClick={onDone}
      >
        {item.icon}
        {item.label}
      </Link>
    );
  }
  return (
    <button
      type="button"
      role="menuitem"
      tabIndex={-1}
      className={itemClassName(item)}
      onClick={() => {
        onDone();
        item.onSelect?.();
      }}
    >
      {item.icon}
      {item.label}
    </button>
  );
}

/**
 * Renders the "…" button and, while open, its menu.
 *
 * @param props.label - the name of the button and the menu
 * @param props.items - the actions, in the order shown
 * @param props.triggerRef - the "…" button's ref, when the caller needs it
 * @param props.triggerClassName - the "…" button's look, when a board draws it another way
 * @returns the button and its menu
 */
export function MoreMenu({ label, items, triggerRef, triggerClassName }: MoreMenuProps) {
  const menuId = useId();
  const ownButtonRef = useRef<HTMLButtonElement>(null);
  const buttonRef = triggerRef ?? ownButtonRef;
  const { isOpen, setIsOpen, wrapperRef, menuRef } = useMenuState();
  // Closes the menu and puts focus back on its button (Escape, or after an action).
  const closeToButton = () => {
    setIsOpen(false);
    // preventScroll: a plain focus() could scroll the page (BUGS, 12 Dec 2026).
    buttonRef.current?.focus({ preventScroll: true });
  };
  return (
    <div ref={wrapperRef} className="relative flex-none">
      <button
        ref={buttonRef}
        type="button"
        aria-label={label}
        aria-haspopup="menu"
        aria-expanded={isOpen}
        aria-controls={isOpen ? menuId : undefined}
        onClick={() => setIsOpen(!isOpen)}
        onKeyDown={(event) => {
          if (event.key !== 'ArrowDown') return;
          event.preventDefault();
          setIsOpen(true);
        }}
        className={
          triggerClassName ??
          'grid size-11 cursor-pointer place-items-center rounded-full text-ink-heading hover:bg-tint'
        }
      >
        <ActionIcon name="more" size={20} />
      </button>
      {isOpen && (
        <div
          ref={menuRef}
          id={menuId}
          role="menu"
          tabIndex={-1}
          aria-label={label}
          onKeyDown={(event) => {
            if (event.key === 'Escape') closeToButton();
            else if (event.key === 'Tab') setIsOpen(false);
            else moveMenuFocus(event, menuRef.current);
          }}
          className="absolute top-full right-0 z-20 mt-1 flex w-56 flex-col gap-1 rounded-card border border-border bg-surface p-2 shadow-popover"
        >
          {items.map((item) => (
            <MenuEntry key={item.key} item={item} onDone={closeToButton} />
          ))}
        </div>
      )}
    </div>
  );
}
