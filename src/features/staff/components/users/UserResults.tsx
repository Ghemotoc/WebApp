/**
 * UserResults: the Users search results (story S1-E11-02; board AdminUsers 8.5's results table):
 * account, status, age check, sanctions and open cases. A plain click on an account opens it in
 * the side panel beside the list, any other click its full page (AccountLink, S1-E11-47).
 * A table on wide screens and label-row cards on phones, as the audit log does (CLAUDE.md rule 21:
 * nothing scrolls sideways at 390 px).
 *
 * Who shows it: UsersPage. What it reads: the results from useUserLookup.
 * Support's role can't see sanctions or cases (architecture 1.8.3), so those cells say so.
 */
import { useTranslation } from 'react-i18next';

import { LabelRows } from '@/components/ui/LabelRows';

import type { UserMatch } from '../../api/userManagement';

import { useAccountWords } from '../../hooks/useAccountWords';

import { AccountLink } from './AccountLink';
import {
  staffTable,
  staffTableBox,
  staffTableCell,
  staffTableHead,
  staffTableHeading,
  staffTableRow,
} from '../../lib/staffTableClasses';

/** The cells of one row, as text, in column order (the account cell is drawn as a link). */
function useCellsOf() {
  const { t } = useTranslation('staff');
  const words = useAccountWords();
  return (match: UserMatch) => [
    words.status(match.status),
    words.ageCheck(match.ageCheckResult, match.ageCheckedAt),
    match.sanctionKinds === null
      ? t('users.notForYourRole')
      : words.sanctionKinds(match.sanctionKinds),
    match.openCaseCount === null ? t('users.notForYourRole') : String(match.openCaseCount),
  ];
}

/**
 * The account cell: "@username" as a link to the account page, and the pen name under it.
 *
 * @returns the cell's content
 */
function AccountCell({ match }: { match: UserMatch }) {
  return (
    <span className="flex flex-col">
      <AccountLink
        userId={match.userId}
        handle={match.handle}
        className="font-semibold text-link underline"
      />
      {match.penName !== null && <span className="type-body text-ink-muted">{match.penName}</span>}
    </span>
  );
}

/**
 * Renders the results.
 *
 * @param props.matches - the accounts found
 * @returns the table and the phone cards
 */
export function UserResults({ matches }: { matches: UserMatch[] }) {
  const { t } = useTranslation('staff');
  const cellsOf = useCellsOf();
  const headings = [
    t('users.columns.status'),
    t('users.columns.ageCheck'),
    t('users.columns.sanctions'),
    t('users.columns.openCases'),
  ];
  return (
    <>
      <div className={`hidden lg:block ${staffTableBox}`}>
        <table className={staffTable}>
          <caption className="sr-only">{t('users.resultsHeading')}</caption>
          <thead className={staffTableHead}>
            <tr>
              <th scope="col" className={staffTableHeading}>
                {t('users.columns.account')}
              </th>
              {headings.map((heading) => (
                <th key={heading} scope="col" className={staffTableHeading}>
                  {heading}
                </th>
              ))}
            </tr>
          </thead>
          <tbody>
            {matches.map((match) => (
              <tr key={match.userId} className={staffTableRow}>
                <td className={staffTableCell}>
                  <AccountCell match={match} />
                </td>
                {cellsOf(match).map((cell, index) => (
                  <td key={headings[index]} className={staffTableCell}>
                    {cell}
                  </td>
                ))}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      <ul className="m-0 flex list-none flex-col gap-4 p-0 lg:hidden">
        {matches.map((match) => (
          <li key={match.userId} className="rounded-card border border-border bg-surface p-4">
            <AccountCell match={match} />
            <LabelRows
              rows={cellsOf(match).map((cell, index) => ({
                label: headings[index] ?? '',
                value: cell,
              }))}
            />
          </li>
        ))}
      </ul>
    </>
  );
}
