/**
 * FinishAccountNotice: sends a member who still owes the date of birth or the email confirmation
 * to the Finish account page once per log-in, then says "Finish the account to post" with a link
 * back on every page until both parts are done (DOB-1b, board H17; is_active_member() keeps the
 * account read-only meanwhile).
 *
 * Who shows it: AccountNotices, at the top of every member page.
 * What it calls: useMyFinishAccount, which reads nothing while the date_of_birth_rules flag is off,
 * and the visit marker in lib/finishAccountVisit.ts. Its words live in the account texts, which
 * every page already has, so the sign-up texts stay out of the first download.
 */
import { useTranslation } from 'react-i18next';
import { Link, Navigate, useLocation } from 'react-router';

import { PageContainer } from '@/components/ui/PageContainer';
import { buttonStyles } from '@/components/ui/buttonStyles';

import { isFinishOwed, useMyFinishAccount } from '../hooks/useMyFinishAccount';
import { wasFinishAccountShown } from '../lib/finishAccountVisit';

/** Pages where neither the trip nor the notice belongs: the page itself, log-in and the legal texts. */
const quietPathPrefixes = [
  '/finish-account',
  '/sign-in',
  '/sign-up',
  '/join',
  '/auth',
  '/legal',
  '/confirm',
];

/**
 * Renders the redirect, the notice, or nothing.
 *
 * @returns a one-time trip to /finish-account, the notice, or nothing
 */
export function FinishAccountNotice() {
  const { t } = useTranslation('account');
  const { pathname, search } = useLocation();
  const { finish, userId } = useMyFinishAccount();
  const isQuietPage = quietPathPrefixes.some((prefix) => pathname.startsWith(prefix));
  if (userId === null || isQuietPage || !isFinishOwed(finish)) return null;
  // Step 1: the first page after this log-in goes to the Finish account page, which then returns.
  const finishAddress = `/finish-account?next=${encodeURIComponent(pathname + search)}`;
  if (!wasFinishAccountShown(userId)) return <Navigate to={finishAddress} replace />;
  // Step 2: afterwards, a calm line on every page while posting stays closed.
  return (
    <PageContainer className="pt-6">
      <section
        aria-labelledby="finish-account-notice-title"
        className="flex flex-col gap-3 rounded-card border border-border bg-surface p-6"
      >
        <h2 id="finish-account-notice-title" className="m-0 type-subheading text-ink-heading">
          {t('finishAccountNotice.heading')}
        </h2>
        <p className="m-0 type-body text-ink">{t('finishAccountNotice.body')}</p>
        <Link to={finishAddress} className={`${buttonStyles({ variant: 'secondary' })} self-start`}>
          {t('finishAccountNotice.action')}
        </Link>
      </section>
    </PageContainer>
  );
}
