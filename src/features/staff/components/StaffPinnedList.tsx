/**
 * StaffPinnedList: the pages a staff member pinned, at the top of the side menu, each with an
 * Unpin button (story S1-E11-42, criteria 1 and 2; the staff canvas Menu board).
 *
 * Who uses it: StaffMenuGroupList, above the five groups, when the menu is unfolded.
 * How it works: a pin is a page address; only the pins the person may still open are listed (a
 * role taken away hides its pins without deleting them). Unpin shows "Unpinned. Undo" for 8 s
 * (useStaffPins). Nothing shows until something is pinned.
 * What it calls: useStaffPins, staffMenuLinkClasses, React Router's NavLink.
 */
import { useTranslation } from 'react-i18next';
import { NavLink } from 'react-router';

import { useStaffPins } from '../hooks/useStaffPins';
import { staffMenuLinkClasses } from '../lib/staffMenuLinkClasses';
import type { StaffAreaPage } from '../staffAreas';

/** What the list needs. */
interface StaffPinnedListProps {
  /** The pages the person may open (pagesForAreas()), to name each pin. */
  pages: StaffAreaPage[];
}

/**
 * Renders the Pinned list.
 *
 * @param props.pages - the pages the person may open
 * @returns the list, or nothing while no page is pinned
 */
export function StaffPinnedList({ pages }: StaffPinnedListProps) {
  const { t } = useTranslation('staff');
  const { pins, unpin, saveFailed } = useStaffPins();
  // Step 1: keep only pins that are still pages this person may open, in the order pinned.
  const pinnedPages = pins
    .map((href) => pages.find((page) => page.href === href))
    .filter((page): page is StaffAreaPage => page !== undefined);
  if (pinnedPages.length === 0 && !saveFailed) return null;

  // Step 2: the eyebrow, then one row per pin: the link and its Unpin button.
  return (
    <section
      aria-labelledby="staff-menu-pinned"
      className="mb-2 border-b border-(--panel-border) pb-2"
    >
      <h2 id="staff-menu-pinned" className="m-0 px-3 py-2 eyebrow">
        {t('pins.pinned')}
      </h2>
      <ul className="m-0 flex list-none flex-col gap-1 p-0">
        {pinnedPages.map((page) => (
          <li key={page.href} className="flex items-center gap-1">
            <NavLink to={page.href} className={(state) => `${staffMenuLinkClasses(state)} flex-1`}>
              {t(page.labelKey)}
            </NavLink>
            <button
              type="button"
              onClick={() => unpin(page.href)}
              aria-label={t('pins.unpinPage', { page: t(page.labelKey) })}
              className="min-h-11 rounded-field px-2 type-meta text-ink-muted underline hover:bg-paper"
            >
              {t('pins.unpin')}
            </button>
          </li>
        ))}
      </ul>
      {/* A refused change puts the list back; this line says so in words. */}
      {saveFailed && (
        <p role="alert" className="m-0 px-3 type-meta text-ink">
          {t('pins.saveFailed')}
        </p>
      )}
    </section>
  );
}
