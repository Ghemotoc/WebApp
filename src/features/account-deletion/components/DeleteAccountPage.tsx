/**
 * DeleteAccountPage: /delete-account, the website's account deletion page (story S1-E13-03,
 * criterion 5; Google Play asks for a web address where people can delete their account without
 * the app, and the Settings board names it).
 *
 * Signed in, it opens Settings › Delete account. Signed out, it is board J19 (NEWLOOK-12b) on the
 * joining band: "Delete an account." with its lead and three notes (stories first, the 14 days,
 * what stays) at the left, and the card at the right with the three numbered steps, Log in and
 * the support address for anyone who can't log in. Delete now is named only while its switch
 * delete_now is on (S1-E13-16).
 * Who shows it: the router, at /delete-account, loaded when opened.
 * What it calls: useSession (features/auth), JoinBand, JoinBandTitle, JoinNotes and JoinStepList;
 * the 14 days are the default of account_deletion_days.
 */
import { Link, Navigate } from 'react-router';

import { JoinBand } from '@/components/ui/JoinBand';
import { JoinBandTitle } from '@/components/ui/JoinBandTitle';
import { JoinNotes } from '@/components/ui/JoinNotes';
import { JoinStepList } from '@/components/ui/JoinStepList';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { brand } from '@/config/brand';
import { useSession } from '@/features/auth/hooks/useSession';
import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';

import { useAccountDeletionTranslation } from '../registerAccountDeletionTranslations';

/** The default number of days (account_deletion_days), for a visitor who isn't signed in. */
const deletionDays = 14;

/** The band's words at the left: the title, the lead and the three notes. */
function DeletePageIntro({ canDeleteNow }: { canDeleteNow: boolean }) {
  const { t } = useAccountDeletionTranslation();
  const days = canDeleteNow ? 'daysOrNow' : 'days';
  return (
    <>
      <JoinBandTitle lines={[t('page.titleLine1'), t('page.titleLine2')]} lead={t('page.lead')} />
      <JoinNotes
        notes={[
          { title: t('page.notes.storiesTitle'), text: t('page.notes.storiesText') },
          {
            title: t(`page.notes.${days}Title`, { count: deletionDays }),
            text: t(`page.notes.${days}Text`, { count: deletionDays }),
          },
          { title: t('page.notes.staysTitle'), text: t('page.notes.staysText') },
        ]}
      />
    </>
  );
}

/** The card: its heading, the steps, Log in and the support address. */
function DeletePageCard({ canDeleteNow }: { canDeleteNow: boolean }) {
  const { t } = useAccountDeletionTranslation();
  const confirmRest = canDeleteNow ? 'confirmRestOrNow' : 'confirmRest';
  return (
    <>
      <h2 id="delete-account-heading" className="m-0 type-title">
        {t('page.heading')}
      </h2>
      <JoinStepList
        label={t('page.stepsLabel')}
        steps={[
          { bold: t('page.steps.logIn') },
          { bold: t('page.steps.openBold'), rest: t('page.steps.openRest') },
          {
            bold: t('page.steps.confirmBold'),
            rest: t(`page.steps.${confirmRest}`, { count: deletionDays }),
          },
        ]}
      />
      <Link to="/sign-in" className={buttonClassName({ size: 'lg' }, 'w-full')}>
        {t('page.logIn')}
      </Link>
      <p className="m-0 type-meta text-ink-muted">
        {t('page.noAccess', { email: brand.supportEmail })}
      </p>
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the page, or a redirect to Settings while signed in
 */
export function DeleteAccountPage() {
  const { t } = useAccountDeletionTranslation();
  const { userId, isKnown } = useSession();
  // Off until the flags arrive, so the page never names a choice that isn't there.
  const canDeleteNow = useFeatureFlags().isOn('delete_now', false);
  if (!isKnown) return <PagePlaceholder shape="text" />;
  if (userId !== null) return <Navigate to="/settings#delete-account" replace />;
  return (
    <>
      <title>{t('page.title')}</title>
      <JoinBand
        intro={<DeletePageIntro canDeleteNow={canDeleteNow} />}
        card={<DeletePageCard canDeleteNow={canDeleteNow} />}
        cardLabel={t('page.heading')}
      />
    </>
  );
}
