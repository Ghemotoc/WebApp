/**
 * StaffSearchButton: "Find anything" in the staff top bar, and Ctrl K (Cmd K on a Mac) from any
 * staff page (story S1-E11-43, criterion 1).
 *
 * Who uses it: StaffLayout, as the staff bar's end slot.
 * How it works: the button and the key both open StaffSearchDialog; when the dialog closes, the
 * focus goes back to what had it before (the button, or the place the key was pressed).
 * What it calls: StaffSearchDialog; the menu's page names come from staffAreas.ts.
 */
import { useEffect, useRef, useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';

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
      <Button variant="secondary" onClick={open} aria-keyshortcuts="Control+K Meta+K">
        {t('search.button')}
        <kbd className="ml-2 type-meta text-ink-muted">{t('search.shortcut')}</kbd>
      </Button>
      <StaffSearchDialog isOpen={isOpen} onClose={close} pages={namedPages} />
    </>
  );
}
