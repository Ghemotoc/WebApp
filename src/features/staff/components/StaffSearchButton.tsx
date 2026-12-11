/**
 * StaffSearchButton: the find field in the staff top bar ("Find a page, account, case or story",
 * board S01, NEWLOOK-14), and Ctrl K (Cmd K on a Mac) from any staff page (story S1-E11-43,
 * criterion 1).
 *
 * Who uses it: StaffLayout, as the staff bar's start slot, right after the Staff tag.
 * How it works: the button and the key both open StaffSearchDialog; when the dialog closes, the
 * focus goes back to what had it before (the button, or the place the key was pressed).
 * What it calls: StaffSearchDialog; the menu's page names come from staffAreas.ts.
 */
import { useEffect, useRef, useState } from 'react';
import { useTranslation } from 'react-i18next';

import { SearchIcon } from '@/components/icons/SearchIcon';

import type { StaffAreaPage } from '../staffAreas';

import { StaffSearchDialog } from './StaffSearchDialog';

/** What the button needs. */
interface StaffSearchButtonProps {
  /** The pages the person may open (pagesForAreas()), for the Pages group. */
  pages: StaffAreaPage[];
}

/**
 * Whether a key press is Ctrl K, or Cmd K on a Mac.
 *
 * @param event - the key press
 * @returns true for the shortcut
 */
function isFindShortcut(event: KeyboardEvent): boolean {
  return (event.ctrlKey || event.metaKey) && !event.altKey && event.key.toLowerCase() === 'k';
}

/**
 * The element that has the focus now, to give it back when the dialog closes.
 *
 * @returns the focused element, or null
 */
function focusedElement(): HTMLElement | null {
  return document.activeElement instanceof HTMLElement ? document.activeElement : null;
}

/**
 * Renders the button and the dialog.
 *
 * @returns the top bar's search button
 */
export function StaffSearchButton({ pages }: StaffSearchButtonProps) {
  const { t } = useTranslation('staff');
  const [isOpen, setIsOpen] = useState(false);
  const focusBefore = useRef<HTMLElement | null>(null);

  /** Opens the dialog, remembering where the focus was. */
  function open() {
    focusBefore.current = focusedElement();
    setIsOpen(true);
  }

  /** Closes the dialog and gives the focus back (criterion 1). */
  function close() {
    setIsOpen(false);
    focusBefore.current?.focus();
  }

  // Step 1: Ctrl K or Cmd K opens it from anywhere on a staff page.
  useEffect(() => {
    function onKeyDown(event: KeyboardEvent) {
      if (!isFindShortcut(event)) return;
      event.preventDefault();
      focusBefore.current = focusedElement();
      setIsOpen(true);
    }
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, []);

  // Step 2: the page names, translated, for the Pages group.
  const namedPages = pages.map((page) => ({ href: page.href, label: t(page.labelKey) }));
  return (
    <>
      {/* Drawn as the board's find field (S01, NEWLOOK-14): a 480 px field-shaped button with the
          search icon, the hint and the shortcut key at its end; it narrows on smaller screens. */}
      <button
        type="button"
        onClick={open}
        aria-keyshortcuts="Control+K Meta+K"
        aria-label={`${t('search.field')} (${t('search.shortcut')})`}
        className="flex h-11 min-w-0 flex-[1_1_240px] items-center gap-3 rounded-field border border-(--control-border) bg-(--field) pr-2 pl-3 text-left type-body text-ink-muted lg:ml-6 lg:max-w-120"
      >
        <SearchIcon />
        <span className="min-w-0 flex-1 truncate">{t('search.field')}</span>
        <kbd className="inline-flex h-6 items-center rounded-cover border border-border bg-paper px-2 type-meta font-semibold whitespace-nowrap text-ink-muted">
          {t('search.shortcut')}
        </kbd>
      </button>
      <StaffSearchDialog isOpen={isOpen} onClose={close} pages={namedPages} />
    </>
  );
}
