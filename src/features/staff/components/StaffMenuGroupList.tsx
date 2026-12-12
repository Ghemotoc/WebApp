/**
 * StaffMenuGroupList: the unfolded staff side menu: the pinned pages, then every group with its heading and links, then
 * "Fold menu" at the foot on wide screens (story S1-E11-41, criteria 1 to 4).
 *
 * Who uses it: StaffSideMenu, which decides which groups are open (useOpenMenuGroups).
 * What it calls: StaffPinnedList (S1-E11-42), StaffMenuGroup for each group, StaffMenuIcon for the Fold button.
 */
import { useTranslation } from 'react-i18next';
import { NavLink } from 'react-router';

import { StaffMenuIcon } from '@/components/icons/StaffMenuIcon';

import type { StaffMenuCounts } from '../api/staffMenuCounts';
import type { OpenMenuGroups } from '../hooks/useStaffMenuState';
import type { StaffAreaPage, StaffPageGroup } from '../staffAreas';

import { staffMenuLinkClasses } from '../lib/staffMenuLinkClasses';
import { StaffMenuGroup } from './StaffMenuGroup';
import { StaffPinnedList } from './StaffPinnedList';

/** What the list needs. */
interface StaffMenuGroupListProps {
  pages: StaffAreaPage[];
  groups: StaffPageGroup[];
  counts: StaffMenuCounts;
  openGroups: OpenMenuGroups;
  onFold: () => void;
}

/**
 * Renders the groups.
 *
 * @param props.pages - every page the person may open, to name the pins (S1-E11-42)
 * @param props.groups - the groups and pages the person may open, in menu order
 * @param props.counts - each group's number
 * @param props.openGroups - which groups are open, and the switch
 * @param props.onFold - folds the menu to the rail
 * @returns the groups, or a short line when the role has no area yet
 */
export function StaffMenuGroupList({
  pages,
  groups,
  counts,
  openGroups,
  onFold,
}: StaffMenuGroupListProps) {
  const { t } = useTranslation('staff');
  if (groups.length === 0) return <p className="m-0 type-body text-ink-muted">{t('menu.empty')}</p>;
  return (
    <div className="flex flex-col gap-1">
      {/* Today, the staff front page, heads the menu (board S09); `end` keeps it from looking
          open on every page under /staff. */}
      <NavLink to="/staff" end className={staffMenuLinkClasses}>
        {t('today.heading')}
      </NavLink>
      {/* The pages this person pinned come next (S1-E11-42). */}
      <StaffPinnedList pages={pages} />
      {groups.map((entry) => (
        <StaffMenuGroup
          key={entry.group}
          group={entry.group}
          pages={entry.pages}
          waiting={counts[entry.group]}
          isOpen={openGroups.isOpen(entry.group)}
          onToggle={() => openGroups.toggle(entry.group)}
        />
      ))}
      {/* Folding is for wide screens only: phones already hide the menu behind "Menu". */}
      <div className="mt-6 hidden lg:block">
        <button
          type="button"
          onClick={onFold}
          className="flex min-h-11 w-full items-center gap-3 rounded-field px-3 type-body text-ink-muted hover:bg-paper"
        >
          <StaffMenuIcon name="fold" />
          {t('menu.fold')}
        </button>
      </div>
    </div>
  );
}
