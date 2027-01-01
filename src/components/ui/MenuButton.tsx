/**
 * MenuButton: a button with words that opens a short menu of links or choices (bundle NEWLOOK-2:
 * the visitor's Read, Write, Together and Classes menus in the top bar, board A02, and the
 * Language menus in the top bar and the footer, every board's footer).
 *
 * A WAI-ARIA menu button with the same keys as MoreMenu (menuKeyboard): Enter, Space or the down
 * arrow opens it, the arrow keys, Home and End move, Escape closes it and puts focus back on the
 * button, Tab or a press outside closes it. An item is a link (it opens its address), a button
 * (it runs its action) or, with isChecked, one choice of a set (role menuitemradio with a tick,
 * so the current choice is never told by colour alone).
 * With opensOnHover (the top bar's visitor menus; BUGS, Robert, 12 Dec 2026), a mouse resting on
 * the button opens the menu too, and leaving closes it (useHoverMenu); keys and taps are unchanged.
 * Focus moves without scrolling the page (preventScroll), because the top bar is sticky and sits
 * inside the page's scroll-padding-top.
 * Who uses it: TopBar's VisitorMenus and LanguageMenu. What it calls: menuKeyboard, useHoverMenu.
 */
import { useId, type ReactNode, type RefObject } from 'react';
import { Link } from 'react-router';

import { CheckIcon } from '@/components/icons/CheckIcon';
import { cn } from '@/lib/utils';

import { moveMenuFocus, useMenuState } from './menuKeyboard';
import { useHoverMenu } from './useHoverMenu';

/** One entry in the menu. */
export interface MenuButtonItem {
  key: string;
  label: string;
  /** Where a link goes; left out for a button. */
  to?: string;
  /** What a press does; left out for a link. */
  onSelect?: () => void;
  /** For a set of choices: whether this one is the current one (a tick, aria-checked). */
  isChecked?: boolean;
  /** The language the label is written in, so a screen reader says it right (WCAG 3.1.2). */
  lang?: string;
}

/** What the menu button needs. */
export interface MenuButtonProps {
  /** What the button shows: its words and any icons. */
  children: ReactNode;
  /** The menu's name, and the button's when its words alone don't say enough. */
  label: string;
  /** Whether the button's own name is the label (true) or its visible words (false). */
  isLabelTheButtonName?: boolean;
  items: MenuButtonItem[];
  /** The button's classes (the quiet button, a top bar word or the footer's small button). */
  triggerClassName: string;
  /** Which edge the menu lines up with, and whether it opens above (the footer) or below. */
  align?: 'start' | 'end';
  opensUpwards?: boolean;
  /** Whether a mouse resting on the button opens the menu (the top bar's visitor menus). */
  opensOnHover?: boolean;
  /** True for a menu as wide as its longest word, 160 px at least (the reader's three dots). */
  fitsItsWords?: boolean;
}

/** The classes every item shares. */
const itemClassName =
  'flex min-h-11 w-full items-center gap-2 rounded-field px-3 text-left type-body text-ink-heading no-underline hover:bg-tint';

/** One item: a link that closes the menu, or a button that closes it and runs its action. */
function MenuEntry({ item, onDone }: { item: MenuButtonItem; onDone: () => void }) {
  if (item.to !== undefined) {
    return (
      <Link
        to={item.to}
        role="menuitem"
        tabIndex={-1}
        lang={item.lang}
        className={itemClassName}
        onClick={onDone}
      >
        {item.label}
      </Link>
    );
  }
  const isChoice = item.isChecked !== undefined;
  return (
    <button
      type="button"
      role={isChoice ? 'menuitemradio' : 'menuitem'}
      aria-checked={isChoice ? item.isChecked : undefined}
      tabIndex={-1}
      lang={item.lang}
      className={itemClassName}
      onClick={() => {
        onDone();
        item.onSelect?.();
      }}
    >
      {/* A choice keeps a 14 px place for its tick, so the names line up. */}
      {isChoice && (
        <span className="inline-flex w-[14px] flex-none">
          {item.isChecked === true && <CheckIcon size={14} />}
        </span>
      )}
      {item.label}
    </button>
  );
}

/** What the open menu needs from its button. */
interface MenuPanelProps extends Pick<
  MenuButtonProps,
  'label' | 'items' | 'align' | 'opensUpwards' | 'fitsItsWords'
> {
  menuRef: RefObject<HTMLDivElement | null>;
  menuId: string;
  /** Closes the menu and leaves the focus where it goes next (Tab). */
  onClose: () => void;
  /** Closes the menu and puts the focus back on the button (Escape, or a choice). */
  onCloseToButton: () => void;
}

/** The open menu: its items, and the keys that move between them or close it. */
function MenuPanel(props: MenuPanelProps) {
  const { menuRef, menuId, label, items, align, opensUpwards } = props;
  return (
    <div
      ref={menuRef}
      id={menuId}
      role="menu"
      tabIndex={-1}
      aria-label={label}
      onKeyDown={(event) => {
        if (event.key === 'Escape') props.onCloseToButton();
        else if (event.key === 'Tab') props.onClose();
        else moveMenuFocus(event, menuRef.current);
      }}
      className={cn(
        'absolute z-40 flex flex-col gap-1 rounded-card border border-border bg-surface p-2 shadow-popover',
        props.fitsItsWords === true ? 'w-max min-w-40' : 'w-56',
        align === 'end' ? 'right-0' : 'left-0',
        opensUpwards === true ? 'bottom-full mb-2' : 'top-full mt-2',
      )}
    >
      {items.map((item) => (
        <MenuEntry key={item.key} item={item} onDone={props.onCloseToButton} />
      ))}
    </div>
  );
}

/**
 * Renders the button and, while open, its menu.
 *
 * @param props.children - the button's words and icons
 * @param props.label - the menu's name
 * @param props.items - the entries, in the order shown
 * @param props.triggerClassName - the button's look
 * @returns the button and its menu
 */
export function MenuButton({
  children,
  label,
  isLabelTheButtonName = false,
  items,
  triggerClassName,
  align = 'start',
  opensUpwards = false,
  opensOnHover = false,
  fitsItsWords = false,
}: MenuButtonProps) {
  const menuId = useId();
  const menuState = useMenuState();
  const { isOpen, setIsOpen, wrapperRef, menuRef } = menuState;
  const hover = useHoverMenu(menuState, opensOnHover);
  // Closes the menu and puts focus back on its button (Escape, or after a choice), without
  // scrolling the page (BUGS, 12 Dec 2026).
  const closeToButton = () => {
    setIsOpen(false);
    wrapperRef.current
      ?.querySelector<HTMLButtonElement>('button[aria-haspopup]')
      ?.focus({ preventScroll: true });
  };
  return (
    <div
      ref={wrapperRef}
      className="relative flex-none"
      onPointerEnter={hover.onPointerEnter}
      onPointerLeave={hover.onPointerLeave}
    >
      <button
        type="button"
        aria-label={isLabelTheButtonName ? label : undefined}
        aria-haspopup="menu"
        aria-expanded={isOpen}
        aria-controls={isOpen ? menuId : undefined}
        onClick={hover.onButtonClick}
        onKeyDown={(event) => {
          if (event.key !== 'ArrowDown') return;
          event.preventDefault();
          setIsOpen(true);
        }}
        className={triggerClassName}
      >
        {children}
      </button>
      {isOpen && (
        <MenuPanel
          menuRef={menuRef}
          menuId={menuId}
          label={label}
          items={items}
          align={align}
          opensUpwards={opensUpwards}
          fitsItsWords={fitsItsWords}
          onClose={() => setIsOpen(false)}
          onCloseToButton={closeToButton}
        />
      )}
    </div>
  );
}
