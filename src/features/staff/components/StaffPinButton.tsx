/**
 * StaffPinButton: "Pin to menu" above a staff page that has its own place in the side menu
 * (story S1-E11-42, criterion 1).
 *
 * Who uses it: StaffLayout, above every staff page; it shows only when the address is exactly one
 * of the menu's pages (a record page such as one case is not a menu page, so it can't be pinned).
 * How it works: a toggle (aria-pressed). Pressing it pins the page to the top of the menu with
 * "Pinned. Undo" for 8 s, or unpins it with "Unpinned. Undo" (useStaffPins). With 6 pins already,
 * pressing it says so beside the button instead of pinning (criterion 1: at most 6).
 * What it calls: useStaffPins, the shared Button, React Router's useLocation.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useLocation } from 'react-router';

import { Button } from '@/components/ui/Button';

import { MOST_PINS } from '../api/staffPreferences';
import { useStaffPins } from '../hooks/useStaffPins';
import type { StaffAreaPage } from '../staffAreas';

/** What the button needs. */
interface StaffPinButtonProps {
  /** The pages the person may open (pagesForAreas()). */
  pages: StaffAreaPage[];
}

/**
 * Renders the button, or nothing on a page that isn't in the menu.
 *
 * @param props.pages - the pages the person may open
 * @returns the Pin button with its message line
 */
export function StaffPinButton({ pages }: StaffPinButtonProps) {
  const { t } = useTranslation('staff');
  const { pathname } = useLocation();
  const { pins, isFull, pin, unpin } = useStaffPins();
  const [isFullShown, setIsFullShown] = useState(false);
  // Step 1: only a menu page has a Pin button.
  const page = pages.find((entry) => entry.href === pathname);
  if (page === undefined) return null;
  const isPinned = pins.includes(page.href);

  /** Pins or unpins, or says why it can't pin. */
  function toggle(href: string) {
    if (isPinned) {
      unpin(href);
      return;
    }
    if (isFull) {
      setIsFullShown(true);
      return;
    }
    pin(href);
  }

  // Step 2: the toggle, then the "6 pinned" line when the person tried to pin a seventh page.
  return (
    <div className="flex flex-wrap items-center gap-3 px-6 pt-4 md:px-8 lg:px-16">
      <Button
        type="button"
        variant="secondary"
        aria-pressed={isPinned}
        aria-describedby={isFullShown ? 'staff-pin-full' : undefined}
        onClick={() => toggle(page.href)}
      >
        {isPinned ? t('pins.pinnedButton') : t('pins.pin')}
      </Button>
      {isFullShown && !isPinned && (
        <p id="staff-pin-full" role="status" className="m-0 type-meta text-ink">
          {t('pins.full', { most: MOST_PINS })}
        </p>
      )}
    </div>
  );
}
