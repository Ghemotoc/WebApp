/**
 * StaffSearchResults: Find anything's result groups, or Recent while the box is empty (story
 * S1-E11-43, criteria 2 and 3; Recent from S1-E11-42, criterion 3).
 *
 * Who uses it: StaffSearchDialog.
 * How it works: each group is a section with its own heading and a list of links; pressing a
 * link opens the record and closes the dialog (onOpen). Nothing here reads the database.
 * What it calls: React Router's Link.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import type { StaffSearchGroup, StaffSearchItem } from '../lib/staffSearchGroups';

/** What the results need. */
interface StaffSearchResultsProps {
  /** The groups to show: the results, or one "recent" group. */
  groups: { name: StaffSearchGroup['name'] | 'recent'; items: StaffSearchItem[] }[];
  onOpen: () => void;
}

/**
 * Renders the groups.
 *
 * @param props.groups - the groups with their lines
 * @param props.onOpen - closes the dialog once a link is pressed
 * @returns one section per group
 */
export function StaffSearchResults({ groups, onOpen }: StaffSearchResultsProps) {
  const { t } = useTranslation('staff');
  return (
    <div className="flex flex-col gap-4">
      {groups.map((group) => (
        <section key={group.name} aria-labelledby={`staff-search-${group.name}`}>
          <h3 id={`staff-search-${group.name}`} className="m-0 px-3 pt-3 pb-2 eyebrow">
            {t(`search.groups.${group.name}`)}
          </h3>
          <ul className="m-0 flex list-none flex-col p-0">
            {group.items.map((item) => (
              <li key={item.key}>
                <Link
                  to={item.href}
                  onClick={onOpen}
                  className="flex min-h-11 flex-wrap items-baseline gap-x-3 rounded-field px-3 py-2 no-underline hover:bg-(--staff-pick)"
                >
                  <span className="type-body font-semibold text-ink-heading">{item.label}</span>
                  {item.detail !== '' && (
                    <span className="type-meta text-ink-muted">{item.detail}</span>
                  )}
                </Link>
              </li>
            ))}
          </ul>
        </section>
      ))}
    </div>
  );
}
