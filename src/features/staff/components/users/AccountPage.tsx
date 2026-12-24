/**
 * AccountPage: /staff/users/:userId, one account in the admin site (story S1-E11-02; board
 * AdminUsers 8.5's account panel; architecture 1.8.4: "Users").
 *
 * What it shows, top to bottom: the username and pen name; the label rows (short user ID with
 * Copy, status, masked email with "Show (logged)", age group and age check, roles); the member
 * details with Change (username, pen name, bio, avatar, country, language; ADMIN-EDIT); the Actions
 * panel (owner, admin, moderator); "Ask for a change" to the person's forum signature (S1-E8-08,
 * moderation staff); the sanctions history with Lift; the open cases; the staff notes (every
 * staff member who may open the account, LOGS-1a); every staff action on the account, paged
 * (owner and admin, LOGS-1b); and the private messages line. Each part shows only for a role
 * that may see it (architecture 1.8.3), and the database checks every one again.
 * Private messages (story criterion 3): this page reads no message, ever; a moderator sees one
 * only on the case page of a report it belongs to (S1-E9, after March).
 * Since S1-E11-48 it uses the staff RecordPage: the username with its status and pen name, the
 * parts above as folding sections remembered per staff member, and Actions and "Ask for a change"
 * in the "What you can do" box on the right.
 * Who shows it: the router, inside StaffLayout. What it calls: useAccount and useAccountActions.
 * Plain components, no doodles (DoD: staff screens).
 */
import type { TFunction } from 'i18next';
import { useTranslation } from 'react-i18next';
import { Link, useParams } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { CustomisationChangeForm } from '@/features/forums/components/CustomisationChangeForm';
import { useStaffAccountCopy } from '@/features/account-copy/hooks/useStaffAccountCopy';
import { AccountSanctions } from '@/features/moderation/components/AccountSanctions';
import { BanAppealPanel } from '@/features/moderation/components/BanAppealPanel';
import { useBanAppeal } from '@/features/moderation/hooks/useBanAppeal';
import { registerModerationTranslations } from '@/features/moderation/registerModerationTranslations';

import { useAccount } from '../../hooks/useAccount';
import { useAccountActions } from '../../hooks/useAccountActions';
import { RecordPage, type RecordSection } from '../record/RecordPage';

import { AccountActions } from './AccountActions';
import { AccountNotes } from './AccountNotes';
import { AccountOpenCases } from './AccountOpenCases';
import { AccountStaffHistory } from './AccountStaffHistory';
import { AccountSummaryRows } from './AccountSummaryRows';
import { AccountDataCopy } from './AccountDataCopy';
import { MemberDetails } from './MemberDetails';

/** useAccount's result, passed down once. */
type Account = ReturnType<typeof useAccount>;

/** The loaded account's summary. */
type Summary = NonNullable<Account['account']>;

/**
 * The Sanctions section, for a role that may see sanctions.
 *
 * @returns the section, or null
 */
function sanctionsSection(
  account: Account,
  summary: Summary,
  actions: ReturnType<typeof useAccountActions>,
  t: TFunction<'staff'>,
): RecordSection | null {
  if (!summary.mayViewSanctions) return null;
  return {
    id: 'sanctions',
    title: t('users.sections.sanctions'),
    summary: t('users.sections.sanctionsSummary', { count: account.sanctions.length }),
    isOpenByDefault: true,
    content: (
      <AccountSanctions
        heading={t('users.sanctionsHeading')}
        sanctions={{ ...actions, sanctions: account.sanctions }}
      />
    ),
  };
}

/**
 * The Data copy section (S1-E13-10): only for a banned account, once the database says there is a copy.
 *
 * @returns the section, or null
 */
function dataCopySection(
  dataCopy: ReturnType<typeof useStaffAccountCopy>,
  t: TFunction<'staff'>,
): RecordSection | null {
  if (dataCopy.copy === null && !dataCopy.loadFailed) return null;
  return {
    id: 'data_copy',
    title: t('users.sections.dataCopy'),
    isOpenByDefault: true,
    content: <AccountDataCopy state={dataCopy} />,
  };
}

/**
 * The Appeal by email section (S1-E10-30): only for a banned account, and only for staff who may record
 * an appeal (moderation and support).
 *
 * @returns the section, or null
 */
function banAppealSection(
  state: ReturnType<typeof useBanAppeal>,
  t: TFunction<'moderation'>,
): RecordSection | null {
  const hasNothing = state.banAppeal === null && state.loadFailure === null;
  if (hasNothing || state.loadFailure === 'not_allowed') return null;
  return {
    id: 'ban_appeal',
    title: t('banAppeal.section'),
    isOpenByDefault: true,
    content: <BanAppealPanel state={state} />,
  };
}

/**
 * The Cases section, for a role that may see open cases.
 *
 * @returns the section, or null
 */
function casesSection(account: Account, t: TFunction<'staff'>): RecordSection | null {
  if (account.openCases === null) return null;
  return {
    id: 'cases',
    title: t('users.sections.cases'),
    summary: t('users.sections.casesSummary', { count: account.openCases.length }),
    isOpenByDefault: true,
    content: <AccountOpenCases cases={account.openCases} />,
  };
}

/**
 * The account's folding sections (story S1-E11-48), each only for a role that may see it.
 *
 * @returns the sections, top to bottom
 */
function useAccountSections(
  account: Account,
  summary: Summary,
  actions: ReturnType<typeof useAccountActions>,
): RecordSection[] {
  const { t } = useTranslation('staff');
  const { t: moderationText } = useTranslation('moderation');
  const userId = summary.userId;
  // An address that was never confirmed hides a ban in the status (account_state() names it first), and
  // that person's copy needs a check too (S1-E13-13). The database answers nothing without a ban.
  const mayBeBanned = summary.status === 'banned' || summary.status === 'email_unconfirmed';
  const dataCopy = useStaffAccountCopy(userId, mayBeBanned);
  const banAppeal = useBanAppeal(userId, mayBeBanned);
  const handle = summary.handle ?? t('shell.noHandle');
  const sections: (RecordSection | null)[] = [
    {
      id: 'about',
      title: t('users.sections.about'),
      summary: t(`users.statuses.${summary.status}`),
      isOpenByDefault: true,
      content: (
        <>
          <AccountSummaryRows summary={summary} account={account} />
          <MemberDetails userId={userId} mayAct={summary.mayAct} />
        </>
      ),
    },
    sanctionsSection(account, summary, actions, t),
    banAppealSection(banAppeal, moderationText),
    dataCopySection(dataCopy, t),
    casesSection(account, t),
    {
      id: 'notes',
      title: t('users.sections.notes'),
      isOpenByDefault: true,
      content: <AccountNotes userId={userId} />,
    },
    summary.mayReadAuditLog
      ? {
          id: 'staff_log',
          title: t('users.sections.staffLog'),
          isOpenByDefault: true,
          content: <AccountStaffHistory userId={userId} handle={handle} />,
        }
      : null,
    {
      id: 'messages',
      title: t('users.sections.messages'),
      isOpenByDefault: true,
      content: <p className="m-0 text-ink-muted">{t('users.messages.text')}</p>,
    },
  ];
  return sections.filter((section): section is RecordSection => section !== null);
}

/**
 * The "What you can do" box: the Actions panel (owner, admin, moderator) and "Ask for a change"
 * to the person's forum signature (S1-E8-08, moderation staff).
 *
 * @returns the box's content, or null when this role can do nothing here
 */
function AccountActionsBox({
  summary,
  actions,
}: {
  summary: Summary;
  actions: ReturnType<typeof useAccountActions>;
}) {
  if (!summary.mayAct && summary.handle === null) return null;
  return (
    <>
      {summary.mayAct && <AccountActions summary={summary} actions={actions} />}
      {summary.handle !== null && (
        <CustomisationChangeForm item="signature" reference={summary.handle} />
      )}
    </>
  );
}

/**
 * The record page once the account is known.
 *
 * @returns the account on the record page layout
 */
function AccountRecord({ account, summary }: { account: Account; summary: Summary }) {
  const { t } = useTranslation('staff');
  const actions = useAccountActions(summary.userId, account.refresh);
  const sections = useAccountSections(account, summary, actions);
  const name = summary.handle === null ? t('shell.noHandle') : `@${summary.handle}`;
  return (
    <RecordPage
      kind="account"
      back={{ href: '/staff/users', label: t('users.account.back') }}
      title={name}
      facts={[
        { text: t(`users.statuses.${summary.status}`), kind: 'state' },
        // MetaLine skips an empty fact, so an account with no pen name shows its state alone.
        { text: summary.penName ?? '' },
      ]}
      sections={sections}
      actions={<AccountActionsBox summary={summary} actions={actions} />}
    />
  );
}

/**
 * The back link and the plain "Account" heading while the account loads or can't be shown.
 *
 * @returns the placeholder heading
 */
function AccountLoading() {
  const { t } = useTranslation('staff');
  return (
    <div className="flex flex-col gap-2">
      <Link to="/staff/users" className="w-fit type-body font-semibold text-link underline">
        {t('users.account.back')}
      </Link>
      <h1 className="m-0 type-title text-ink-heading">{t('users.account.loading')}</h1>
    </div>
  );
}

/**
 * Renders the page.
 *
 * @returns the account screen
 */
export function AccountPage() {
  const { i18n } = useTranslation();
  registerModerationTranslations(i18n);
  const { t } = useTranslation('staff');
  const { userId = '' } = useParams();
  const account = useAccount(userId);
  const failure = account.failure;
  return (
    <PageContainer className="flex flex-col gap-6 pt-12 pb-8">
      <title>{t('users.account.documentTitle', { handle: account.account?.handle ?? '' })}</title>
      {failure === 'not_allowed' && <p className="m-0 text-ink-muted">{t('users.notAllowed')}</p>}
      {failure !== null && failure !== 'not_allowed' && (
        <Notice tone="error">{t(`users.failures.${failure}`)}</Notice>
      )}
      {account.account === null ? (
        <AccountLoading />
      ) : (
        <AccountRecord account={account} summary={account.account} />
      )}
    </PageContainer>
  );
}
