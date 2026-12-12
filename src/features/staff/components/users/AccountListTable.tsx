/**
 * AccountListTable: the rows of the full account list in Staff › Users (Robert, 26 Nov 2026).
 * A table on wide screens and label-row cards on phones, as UserResults does (CLAUDE.md rule 21:
 * nothing scrolls sideways at 390 px). Kept thin on purpose: it only draws what it is given. Since
 * S1-E11-47 each account's AccountLink opens it in the side panel beside the list.
 *
 * Who shows it: AccountList. What it reads: the accounts and shown emails from useAccountList.
 */
import type { ReactNode } from 'react';
import { useTranslation } from 'react-i18next';

import { LabelRows } from '@/components/ui/LabelRows';
import { countryName } from '@/features/discovery/lib/countryNames';

import type { ListedAccount } from '../../api/accountList';

import { useAccountWords } from '../../hooks/useAccountWords';

import { AccountLink } from './AccountLink';

import { AccountListEmail } from './AccountListEmail';
import {
  staffTable,
  staffTableBox,
  staffTableCell,
  staffTableHead,
  staffTableHeading,
  staffTableRow,
} from '../../lib/staffTableClasses';

/** What the table needs. */
interface AccountListTableProps {
  accounts: ListedAccount[];
  shownEmails: Record<string, string>;
  onShowEmail: (userId: string) => void;
}

/** What the table and the cards share: the rows and how to draw one email cell. */
interface RowsProps {
  accounts: ListedAccount[];
  emailOf: (account: ListedAccount) => ReactNode;
}

/**
 * The account cell: the pen name over "@username", the username a link to the account page.
 *
 * @returns the cell's content
 */
function AccountCell({ account }: { account: ListedAccount }) {
  return (
    <span className="flex flex-col">
      {account.penName !== null && (
        <span className="font-semibold text-ink">{account.penName}</span>
      )}
      <AccountLink
        userId={account.userId}
        handle={account.handle}
        className="text-link underline"
      />
    </span>
  );
}

/**
 * The status cell: the account status, and any sanctions under it in the warning colour.
 *
 * @returns the cell's content
 */
function StatusCell({ account }: { account: ListedAccount }) {
  const words = useAccountWords();
  return (
    <span className="flex flex-col">
      <span>{words.status(account.status)}</span>
      {account.sanctionKinds.length > 0 && (
        <span className="text-(--staff-warn)">{words.sanctionKinds(account.sanctionKinds)}</span>
      )}
    </span>
  );
}

/**
 * The plain-text cells of one row, in column order after the account and email cells.
 *
 * @returns a function from an account to its cells
 */
function usePlainCells() {
  const { t, i18n } = useTranslation('staff');
  const words = useAccountWords();
  return (account: ListedAccount) => [
    account.countryCode === null
      ? t('users.list.noCountry')
      : countryName(account.countryCode, i18n.language),
    words.ageBand(account.ageBand),
    words.date(account.joinedAt),
    account.lastUsedOn === null ? t('users.list.neverUsed') : words.date(account.lastUsedOn),
  ];
}

/** The column headings after the account and email columns, and the cells under them. */
function useColumns() {
  const { t } = useTranslation('staff');
  return {
    plainHeadings: [
      t('users.list.columns.country'),
      t('users.list.columns.ageGroup'),
      t('users.list.columns.joined'),
      t('users.list.columns.lastUsed'),
    ],
    plainCells: usePlainCells(),
  };
}

/**
 * The table, from 1024 px.
 *
 * @returns the table
 */
function WideTable({ accounts, emailOf }: RowsProps) {
  const { t } = useTranslation('staff');
  const { plainHeadings, plainCells } = useColumns();
  const headingClass = staffTableHeading;
  return (
    // Board S05 (NEWLOOK-14): the shared staff table box, from 1024 px.
    <div className={`hidden lg:block ${staffTableBox}`}>
      <table className={staffTable}>
        <caption className="sr-only">{t('users.list.heading')}</caption>
        <thead className={staffTableHead}>
          <tr>
            <th scope="col" className={headingClass}>
              {t('users.columns.account')}
            </th>
            <th scope="col" className={headingClass}>
              {t('users.list.columns.email')}
            </th>
            {plainHeadings.map((heading) => (
              <th key={heading} scope="col" className={headingClass}>
                {heading}
              </th>
            ))}
            <th scope="col" className={headingClass}>
              {t('users.columns.status')}
            </th>
          </tr>
        </thead>
        <tbody>
          {accounts.map((account) => (
            <tr key={account.userId} className={staffTableRow}>
              <td className={staffTableCell}>
                <AccountCell account={account} />
              </td>
              <td className={staffTableCell}>{emailOf(account)}</td>
              {plainCells(account).map((cell, index) => (
                <td key={plainHeadings[index]} className={staffTableCell}>
                  {cell}
                </td>
              ))}
              <td className={staffTableCell}>
                <StatusCell account={account} />
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}

/**
 * The label-row cards, under 1024 px.
 *
 * @returns the list of cards
 */
function PhoneCards({ accounts, emailOf }: RowsProps) {
  const { t } = useTranslation('staff');
  const { plainHeadings, plainCells } = useColumns();
  return (
    <ul className="m-0 flex list-none flex-col gap-4 p-0 lg:hidden">
      {accounts.map((account) => (
        <li key={account.userId} className="rounded-card border border-border bg-surface p-4">
          <AccountCell account={account} />
          <LabelRows
            rows={[
              { label: t('users.list.columns.email'), value: emailOf(account) },
              ...plainCells(account).map((cell, index) => ({
                label: plainHeadings[index] ?? '',
                value: cell,
              })),
              { label: t('users.columns.status'), value: <StatusCell account={account} /> },
            ]}
          />
        </li>
      ))}
    </ul>
  );
}

/**
 * Renders the rows.
 *
 * @returns the table and the phone cards
 */
export function AccountListTable({ accounts, shownEmails, onShowEmail }: AccountListTableProps) {
  const emailOf = (account: ListedAccount) => (
    <AccountListEmail
      account={account}
      shownEmail={shownEmails[account.userId]}
      onShow={onShowEmail}
    />
  );
  return (
    <>
      <WideTable accounts={accounts} emailOf={emailOf} />
      <PhoneCards accounts={accounts} emailOf={emailOf} />
    </>
  );
}
