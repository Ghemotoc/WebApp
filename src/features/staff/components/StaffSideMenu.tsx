/**
 * StaffSideMenu: the admin site's side menu, with the areas in five groups that fold (bundle
 * DASH-1 for the groups, Robert picked "Safety, People, Content, Website, System" on 6 Nov 2026,
 * 18:34 UTC; story S1-E11-41 for the folding, staff redesign approved by Robert, 27 Nov 2026).
 *
 * Who uses it: StaffLayout, with only the pages the database allows the person (my_staff_areas()
 * through pagesForAreas()). It draws its own column beside the page, so the column narrows to the
 * rail when folded, and keeps the fold and groups per staff account on this device
 * (useStaffMenuState). Showing an area
 * here is a convenience, never the protection: the server checks the role on every staff action
 * (architecture 1.8.1; criterion 5).
 * How it works:
 *   - Each group's heading opens and closes it; only the group holding the open page starts open,
 *     plus Safety while a removal order is open (criteria 1, 3 and 6). Each heading carries the
 *     number of items waiting for this person (criterion 2).
 *   - "Fold menu" turns it into a 64 px rail of icons on wide screens (criterion 4, StaffMenuRail).
 *   - The pages the person pinned sit above the groups (S1-E11-42, StaffPinnedList).
 *   - On phones and tablets a "Menu" button above the page opens the full list, so 23 links never
 *     crowd a small screen (CLAUDE.md rule 21); the rail is for wide screens only.
 * What it calls: staffAreas.ts (groupStaffPages, activeMenuGroup), useStaffMenuCounts,
 * useRememberStaffRecord (S1-E11-42), useOpenMenuGroups, StaffMenuGroupList, StaffMenuRail.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useLocation } from 'react-router';

import { ChevronDownIcon } from '@/components/icons/ChevronDownIcon';

import type { StaffMenuCounts } from '../api/staffMenuCounts';
import { useRememberStaffRecord } from '../hooks/useRememberStaffRecord';
import { useStaffMenuCounts } from '../hooks/useStaffDashboard';
import { useOpenMenuGroups, useStaffMenuState } from '../hooks/useStaffMenuState';
import {
  activeMenuGroup,
  groupStaffPages,
  type StaffAreaPage,
  type StaffMenuGroup as GroupName,
} from '../staffAreas';

import { StaffMenuGroupList } from './StaffMenuGroupList';
import { StaffMenuRail } from './StaffMenuRail';

/** What the side menu needs. */
interface StaffSideMenuProps {
  /** The pages the person may open, in menu order (pagesForAreas()). */
  pages: StaffAreaPage[];
}

/**
 * The groups that open on their own on a page: the one holding the page (criterion 1), and Safety
 * while a removal order is open (criterion 6).
 *
 * @param pages - the pages the person may open
 * @param pathname - the address being shown
 * @param counts - the group numbers, which say whether a removal order is open
 * @returns the groups to open
 */
function groupsOpenOnTheirOwn(
  pages: StaffAreaPage[],
  pathname: string,
  counts: StaffMenuCounts,
): GroupName[] {
  const groups: GroupName[] = [];
  const pageGroup = activeMenuGroup(pages, pathname);
  if (pageGroup !== null) groups.push(pageGroup);
  if (counts.safety?.isWarning === true) groups.push('safety');
  return groups;
}

/**
 * The side menu column's classes. From 1024 px the menu is the lilac column of board S01 beside the
 * page (248 px, the bar's colour with its line on the right, so the page sits in one L-shaped
 * frame); folded, it is the 72 px rail of board S09, so the page gets the width (criterion 4).
 * Under 1024 px it is a row above the page with the "Menu" button.
 *
 * @param isFolded - whether the person folded the menu
 * @returns the classes
 */
function menuColumnClasses(isFolded: boolean): string {
  const wide =
    'lg:shrink-0 lg:border-r lg:border-(--panel-border) lg:bg-(--nav-glass) lg:pt-4 lg:pb-6';
  if (isFolded) return `px-4 pt-6 md:px-8 ${wide} lg:w-18 lg:px-3`;
  return `px-4 pt-6 md:px-8 ${wide} lg:w-62 lg:px-3`;
}

/**
 * Whether the phone's "Menu" list is open. It closes whenever a link opens another page, so the
 * page shows at once.
 *
 * @param pathname - the address being shown
 * @returns the open state and its setter
 */
function usePhoneMenu(pathname: string): [boolean, (change: (open: boolean) => boolean) => void] {
  const [isOpen, setIsOpen] = useState(false);
  const [shownPath, setShownPath] = useState(pathname);
  if (shownPath !== pathname) {
    setShownPath(pathname);
    setIsOpen(false);
  }
  return [isOpen, setIsOpen];
}

/**
 * Renders the side menu.
 *
 * @returns the column with the navigation, named "Staff" for screen readers
 */
export function StaffSideMenu({ pages }: StaffSideMenuProps) {
  const menu = useStaffMenuState();
  const { t } = useTranslation();
  const { t: tStaff } = useTranslation('staff');
  const { pathname } = useLocation();
  const counts = useStaffMenuCounts();
  useRememberStaffRecord(); // each record page opened, for Recent (S1-E11-42)
  // Step 1: the phone menu, closed again whenever a link opens another page.
  const [isPhoneMenuOpen, setIsPhoneMenuOpen] = usePhoneMenu(pathname);
  // Step 2: the groups that open on their own here: the page's own, and Safety while urgent.
  const groups = groupStaffPages(pages);
  const openGroups = useOpenMenuGroups(
    menu,
    groupsOpenOnTheirOwn(pages, pathname, counts),
    pathname,
  );

  return (
    <aside className={menuColumnClasses(menu.isFolded)}>
      <nav aria-label={t('staff.navigation')} className="flex flex-col gap-3 lg:sticky lg:top-24">
        {/* Step 3: the button only phones and tablets see; wide screens always show the menu. */}
        <button
          type="button"
          aria-expanded={isPhoneMenuOpen}
          aria-controls="staff-side-menu-groups"
          onClick={() => setIsPhoneMenuOpen((open) => !open)}
          className="inline-flex min-h-11 w-fit items-center gap-2 rounded-field border border-(--control-border) bg-(--field) px-4 font-semibold text-ink-heading lg:hidden"
        >
          {tStaff('menu.toggle')}
          {/* The chevron turns over while the menu is open (a plain icon, DoD design rules). */}
          <ChevronDownIcon className={isPhoneMenuOpen ? 'rotate-180' : undefined} />
        </button>
        {/* Step 4: on wide screens a folded menu is the rail of icons. */}
        {menu.isFolded && groups.length > 0 && (
          <div className="hidden lg:block">
            <StaffMenuRail
              groups={groups.map((entry) => entry.group)}
              counts={counts}
              onOpenGroup={menu.unfoldWithGroup}
              onUnfold={() => menu.setFolded(false)}
            />
          </div>
        )}
        {/* Step 5: the full menu: the groups, then "Fold menu" at the foot (wide screens only). */}
        <div
          id="staff-side-menu-groups"
          className={`${isPhoneMenuOpen ? 'block' : 'hidden'} ${menu.isFolded ? 'lg:hidden' : 'lg:block'}`}
        >
          <StaffMenuGroupList
            pages={pages}
            groups={groups}
            counts={counts}
            openGroups={openGroups}
            onFold={() => menu.setFolded(true)}
          />
        </div>
      </nav>
    </aside>
  );
}
