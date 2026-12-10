/**
 * FinishAccountPage (/finish-account, noindex): the one calm page a member sees after logging in
 * while the account still owes the date of birth or the email confirmation (DOB-1b, board H17;
 * Robert, 9 Dec 2026: existing members are asked at their next sign-in). Reading stays open.
 *
 * Who shows it: the router; FinishAccountNotice sends the member here once per log-in and links
 * here from every page until both parts are done.
 * What it calls: useMyFinishAccount (my_finish_account(), set_my_birth_date(), the resend) and
 * FinishAccountCard. Signed out it goes to Log in; with nothing owed (or the date-of-birth rules
 * off) it goes on to where the member was heading.
 * The full new-look Getting-in frame (hero "Almost there.", the setup bar) comes with that bundle;
 * until then the page uses the shared AuthCard (docs/board-fixes.md).
 */
import { useEffect } from 'react';
import { Navigate, useSearchParams } from 'react-router';

import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { useAuthTranslation } from '@/features/auth/registerAuthTranslations';

import { isFinishOwed, useMyFinishAccount } from '../hooks/useMyFinishAccount';
import { markFinishAccountShown, safeNextPath } from '../lib/finishAccountVisit';

import { FinishAccountCard } from './FinishAccountCard';

/**
 * Renders the page, or sends the member on.
 *
 * @returns the card, a redirect, the load problem, or grey placeholder blocks while loading
 */
export function FinishAccountPage() {
  const { t } = useAuthTranslation();
  const [searchParams] = useSearchParams();
  const nextPath = safeNextPath(searchParams.get('next'));
  const { finish, loadFailed, saveDate, resend, userId } = useMyFinishAccount();

  // Seen once per log-in: coming here by hand counts too, so the notice doesn't send them again.
  useEffect(() => {
    if (userId !== null) markFinishAccountShown(userId);
  }, [userId]);

  if (userId === null) return <Navigate to="/sign-in" replace />;
  if (loadFailed) {
    return (
      <p role="alert" className="m-0 p-6 type-body text-ink">
        {t('finishAccount.loadFailed')}
      </p>
    );
  }
  // Grey blocks while the account loads, never an empty page (Robert, 10 Dec 2026; NEWLOOK-QA).
  if (finish === undefined) return <PagePlaceholder shape="text" />;
  if (!isFinishOwed(finish) || finish === null) return <Navigate to={nextPath} replace />;
  return (
    <FinishAccountCard
      finish={finish}
      nextPath={nextPath}
      saveDate={(isoDate) => saveDate.mutateAsync(isoDate)}
      resend={(email) => resend.mutateAsync(email)}
    />
  );
}
