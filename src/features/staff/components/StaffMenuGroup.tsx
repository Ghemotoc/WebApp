/**
 * StaffMenuGroup: one group of the staff side menu (Safety, People, Content, Website or System),
 * with a heading that opens and closes it and the group's links (story S1-E11-41).
 *
 * Who uses it: StaffSideMenu, once per group the person may open.
 * How it works: the heading is a disclosure button (aria-expanded, aria-controls) inside an h2, so
 * it reads as a heading and works by Tab, Enter and Space (criterion 3). A closed or open group
 * shows one number: the items waiting in it for this person (criterion 2), in the warning colour
 * while a removal order is open (criterion 6). Drawn as on the staff canvas Menu board.
 * What it calls: React Router's NavLink for the links.
 */
import { useTranslation } from 'react-i18next';
import { NavLink } from 'react-router';

import { ChevronRightIcon } from '@/components/icons/ChevronRightIcon';
import { dateLocaleFor } from '@/lib/romania-time';

import type { StaffMenuGroupCount } from '../api/staffMenuCounts';
import type { StaffAreaPage, StaffMenuGroup as StaffMenuGroupName } from '../staffAreas';

/** A menu link's classes: the quiet tint and semibold text when it is the page being shown. */
function menuLinkClasses({ isActive }: { isActive: boolean }): string {
  const shared =
    'flex min-h-11 items-center rounded-field px-3 type-body no-underline hover:bg-tint';
  return isActive ? `${shared} bg-tint font-semibold text-ink-heading` : `${shared} text-ink`;
}

/**
 * The group's number, as a small pill: plain, or in the warning colours while a removal order is
 * open. Screen readers hear "37 waiting", and the warning in words, not by colour alone.
 *
 * @param props.waiting - the group's number
 * @returns the pill, or nothing when nothing waits and nothing is urgent
 */
export function StaffMenuCountPill({ waiting }: { waiting: StaffMenuGroupCount | undefined }) {
  const { t, i18n } = useTranslation('staff');
  if (waiting === undefined) return null;
  const shown = waiting.count.toLocaleString(dateLocaleFor(i18n.language));
  const colours = waiting.isWarning
    ? 'border-(--warning-border) bg-(--warning-bg) text-(--warning-text)'
    : 'border-border bg-surface text-ink-muted';
  return (
    <span
      className={`ml-auto inline-flex h-6 min-w-6 items-center justify-center rounded-full border px-2 type-meta font-semibold ${colours}`}
    >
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
          className="flex min-h-11 w-full items-center gap-2 rounded-field px-3 text-left hover:bg-tint"
        >
          {/* The chevron turns down while the group is open (a plain arrow, DoD design rules). */}
          <ChevronRightIcon className={isOpen ? 'rotate-90' : undefined} />
          <span className="eyebrow">{t(`menuGroups.${group}`)}</span>
          <StaffMenuCountPill waiting={waiting} />
        </button>
      </h2>
      <ul id={listId} hidden={!isOpen} className="m-0 flex list-none flex-col gap-1 py-1 pl-3">
        {pages.map((page) => (
          <li key={page.href}>
            <NavLink to={page.href} className={menuLinkClasses}>
              {t(page.labelKey)}
            </NavLink>
          </li>
        ))}
      </ul>
    </section>
  );
}
