/**
 * AccountRowPanel: one account in the side panel beside the Users lists (story S1-E11-47; staff
 * redesign STAFF-5, approved by Robert, 27 Nov 2026: "Side panel: summary + Warn, Suspend, Ban,
 * Sign out everywhere with reason field").
 *
 * It shows the account page's label rows (short user ID, status, the email masked until "Show",
 * which the database logs, the age group and age check, never a year of birth) and, for a role
 * that may act, the four main actions, each with its reason field. Everything else (member
 * details, sanctions history, notes, staff history) stays on the full page, one click away.
 * Who shows it: UsersPage, when the address holds ?open=<user ID>. What it calls: useAccount (the
 * same reads as the account page, checked by the database) and useAccountActions; the panel's
 * frame, Close, Escape and "Open full page" are StaffRowPanel's.
 */
import { useTranslation } from 'react-i18next';

import { Notice } from '@/components/ui/Notice';

import { useAccount } from '../../hooks/useAccount';
import { useAccountActions } from '../../hooks/useAccountActions';
import { StaffRowPanel } from '../list/StaffRowPanel';

import { AccountActions } from './AccountActions';
import type { AccountActionKind } from './AccountActionForm';
import { AccountSummaryRows } from './AccountSummaryRows';

/** The actions the side panel offers; the rest are on the account page. */
const panelActionKinds: readonly AccountActionKind[] = [
  'warning',
  'suspension',
  'ban',
  'sign_out_everywhere',
];

/** What the panel needs. */
interface AccountRowPanelProps {
  userId: string;
  onClose: () => void;
}

/**
 * Renders the panel.
 *
 * @returns the side panel for one account
 */
export function AccountRowPanel({ userId, onClose }: AccountRowPanelProps) {
  const { t } = useTranslation('staff');
  const account = useAccount(userId);
  const actions = useAccountActions(userId, account.refresh);
  const summary = account.account;
  // Step 1: the heading is the username, or a loading line until the account is read.
  let title = t('users.account.loading');
  if (summary !== null)
    title = summary.handle === null ? t('shell.noHandle') : `@${summary.handle}`;
  return (
    <StaffRowPanel title={title} fullPageHref={`/staff/users/${userId}`} onClose={onClose}>
      {/* Step 2: a refusal or a failure, in plain words. */}
      {account.failure === 'not_allowed' && (
        <p className="m-0 text-ink-muted">{t('users.notAllowed')}</p>
      )}
      {account.failure !== null && account.failure !== 'not_allowed' && (
        <Notice tone="error">{t(`users.failures.${account.failure}`)}</Notice>
      )}
      {/* Step 3: the summary, then the four main actions for a role that may act. */}
      {summary !== null && (
        <>
          {summary.penName !== null && <p className="m-0 text-ink-muted">{summary.penName}</p>}
          <AccountSummaryRows summary={summary} account={account} />
          {summary.mayAct && (
            <AccountActions summary={summary} actions={actions} onlyKinds={panelActionKinds} />
          )}
        </>
      )}
    </StaffRowPanel>
  );
}
