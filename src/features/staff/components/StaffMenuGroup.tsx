/**
 * StaffMenuGroup: one group of the staff side menu (Safety, People, Content, Website or System),
 * with a heading that opens and closes it and the group's links (story S1-E11-41).
 *
 * Who uses it: StaffSideMenu, once per group the person may open.
 * How it works: the heading is a disclosure button (aria-expanded, aria-controls) inside an h2, so
 * it reads as a heading and works by Tab, Enter and Space (criterion 3). A closed or open group
 * shows one number: the items waiting in it for this person (criterion 2), in the warning colour
 * while a removal order is open (criterion 6). Drawn as on the new-look board S01 (NEWLOOK-14): the
 * group's icon, its name as an eyebrow, the number and a chevron that turns over while open.
 * What it calls: React Router's NavLink for the links, styled by lib/staffMenuLinkClasses.ts.
 */
import { useTranslation } from 'react-i18next';
import { NavLink } from 'react-router';

import { ChevronDownIcon } from '@/components/icons/ChevronDownIcon';
import { StaffMenuIcon } from '@/components/icons/StaffMenuIcon';
import { dateLocaleFor } from '@/lib/romania-time';

import type { StaffMenuGroupCount } from '../api/staffMenuCounts';
import { staffMenuLinkClasses } from '../lib/staffMenuLinkClasses';
import type { StaffAreaPage, StaffMenuGroup as StaffMenuGroupName } from '../staffAreas';

/**
 * The classes of a group's number (board S01): plain semibold meta text in the menu, or a small
 * badge on the folded rail (board S09); both turn the staff warning colour while a removal order
 * is open.
 *
 * @param isBadge - true for the rail's badge
 * @param isWarning - true while a removal order is open
 * @returns the classes
 */
function countClasses(isBadge: boolean, isWarning: boolean): string {
  const colour = isWarning ? 'text-(--staff-warn)' : 'text-ink-muted';
  if (!isBadge) return `ml-auto inline-flex items-center type-meta font-semibold ${colour}`;
  const edge = isWarning ? 'border-(--staff-warn)' : 'border-border';
  return `inline-flex h-5 min-w-6 items-center justify-center rounded-cover border bg-paper px-1 type-meta font-semibold ${edge} ${colour}`;
}

/**
 * The group's number: plain, or in the warning colour while a removal order is open. Screen
 * readers hear "37 waiting", and the warning in words, not by colour alone.
 *
 * @param props.waiting - the group's number
 * @param props.isBadge - true on the folded rail, where it sits on the icon's corner
 * @returns the number, or nothing when nothing waits and nothing is urgent
 */
export function StaffMenuCountPill({
  waiting,
  isBadge = false,
}: {
  waiting: StaffMenuGroupCount | undefined;
  isBadge?: boolean;
}) {
  const { t, i18n } = useTranslation('staff');
  if (waiting === undefined) return null;
  const shown = waiting.count.toLocaleString(dateLocaleFor(i18n.language));
  return (
    <span className={countClasses(isBadge, waiting.isWarning)}>
      <span aria-hidden="true">{shown}</span>
      <span className="sr-only">
        {t('menu.waiting', { count: waiting.count, formattedCount: shown })}
        {waiting.isWarning ? `. ${t('menu.removalOrderOpen')}` : ''}
      </span>
    </span>
  );
}

/** What one group needs to draw itself. */
interface StaffMenuGroupProps {
  group: StaffMenuGroupName;
  pages: StaffAreaPage[];
  waiting: StaffMenuGroupCount | undefined;
  isOpen: boolean;
  onToggle: () => void;
}

/**
 * Renders one group.
 *
 * @param props.group - which group
 * @param props.pages - the group's pages the person may open, in menu order
 * @param props.waiting - the group's number, or undefined when nothing waits
 * @param props.isOpen - whether the links show
 * @param props.onToggle - opens or closes the group
 * @returns the group's heading and, when open, its links
 */
export function StaffMenuGroup({ group, pages, waiting, isOpen, onToggle }: StaffMenuGroupProps) {
  const { t } = useTranslation('staff');
  const listId = `staff-menu-group-${group}`;
  return (
    <section>
      <h2 className="m-0">
        <button
          type="button"
          aria-expanded={isOpen}
          aria-controls={listId}
          onClick={onToggle}
          className="mt-1 flex min-h-11 w-full items-center gap-3 rounded-field px-3 text-left text-ink hover:bg-paper"
        >
          <StaffMenuIcon name={group} />
          <span className="flex-1 eyebrow">{t(`menuGroups.${group}`)}</span>
          <StaffMenuCountPill waiting={waiting} />
          {/* The chevron turns over while the group is open (a plain arrow, DoD design rules). */}
          <ChevronDownIcon className={isOpen ? 'rotate-180' : undefined} />
        </button>
      </h2>
      <ul id={listId} hidden={!isOpen} className="m-0 flex list-none flex-col gap-1 py-1 pl-3">
        {pages.map((page) => (
          <li key={page.href}>
            <NavLink to={page.href} className={staffMenuLinkClasses}>
              {t(page.labelKey)}
            </NavLink>
          </li>
        ))}
      </ul>
    </section>
  );
}
