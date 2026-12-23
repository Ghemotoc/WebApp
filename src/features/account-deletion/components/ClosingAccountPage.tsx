/**
 * ClosingAccountPage: what a closing account sees until it is deleted for good or kept (story
 * S1-E13-03; board J18-AccountClosing, NEWLOOK-12b).
 *
 * On the joining band as board J18 draws it: "Closing." with a lead naming the last day to keep
 * the account and two notes (the days left, "Changed the mind?") at the left; at the right the
 * "Account closing" card with the state box ("Deleted for good on …"), "Keep the account" and
 * "Log out". Below, on the lilac, the person can still download a copy of their data (GDPR
 * art. 15 and 20; bundle INACTIVE-2): downloading doesn't keep the account. An account that
 * closed because nobody used it for 5 years reads its own lead and a line in the card that say
 * so. Nothing else of the app is shown: the account can't write, and its profile, stories and
 * comments are hidden from everyone. While the switch delete_now is on, "Delete now" stands under
 * Log out and asks once in the delete dialog (S1-E13-16).
 * Who shows it: AccountClosingGate. What it calls: useCancelAccountDeletion, signOutHere
 * (features/auth) for "Log out", which then goes to the home page, JoinBand and its parts, and
 * DownloadMyDataSection (features/data-export), loaded only here so the first load of every
 * other page stays small.
 */
import { lazy, Suspense, useState } from 'react';
import { useNavigate } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { JoinBand } from '@/components/ui/JoinBand';
import { JoinBandTitle } from '@/components/ui/JoinBandTitle';
import { JoinNotes } from '@/components/ui/JoinNotes';
import { JoinState } from '@/components/ui/JoinState';
import { Notice } from '@/components/ui/Notice';
import { requireClient } from '@/features/account/hooks/useMyNames';
import { signOutHere } from '@/features/auth/api/signIn';
import { formatLocalDate } from '@/lib/local-time';

import type { ClosingReason } from '../api/accountDeletion';
import { useCancelAccountDeletion } from '../hooks/useAccountDeletion';
import { cameBackToConfirm } from '../lib/cameBackToConfirm';
import { useAccountDeletionTranslation } from '../registerAccountDeletionTranslations';

import { DeleteAccountDialog } from './DeleteAccountDialog';

/** Download my data, fetched when the closing page opens. */
const DownloadMyDataSection = lazy(async () => {
  const { DownloadMyDataSection: Section } =
    await import('@/features/data-export/components/DownloadMyDataSection');
  return { default: Section };
});

/** What the page needs: the day of the final deletion and why the account is closing. */
interface ClosingAccountPageProps {
  /** When the account is deleted for good (ISO time). */
  deleteAfter: string;
  /** 'requested' (the person asked) or 'unused' (nobody used it for 5 years). */
  reason: ClosingReason;
  /** True when the last log-in is recent enough to confirm a deletion. */
  signedInRecently: boolean;
  /** True while the switch delete_now is on (S1-E13-16). */
  canDeleteNow: boolean;
}

/** One day in milliseconds, for the days left. */
const dayInMs = 24 * 60 * 60 * 1000;

/**
 * The whole days left until the final deletion, at least 1 while the account is still closing.
 *
 * @param deleteAfter - when the account is deleted for good (ISO time)
 * @returns the days left
 */
function daysLeftUntil(deleteAfter: string): number {
  return Math.max(1, Math.ceil((new Date(deleteAfter).getTime() - Date.now()) / dayInMs));
}

/** The band's words at the left: "Closing.", the lead and the two notes. */
function ClosingIntro({
  deleteAfter,
  reason,
}: Pick<ClosingAccountPageProps, 'deleteAfter' | 'reason'>) {
  const { t, i18n } = useAccountDeletionTranslation();
  const date = formatLocalDate(new Date(deleteAfter), i18n.language);
  const daysLeft = daysLeftUntil(deleteAfter);
  return (
    <>
      <JoinBandTitle
        lines={[t('closing.title')]}
        lead={t(reason === 'unused' ? 'closing.unusedLead' : 'closing.lead', { date })}
      />
      <JoinNotes
        notes={[
          {
            title: t('closing.notes.daysTitle', { count: daysLeft }),
            text: t('closing.notes.daysText'),
          },
          { title: t('closing.notes.mindTitle'), text: t('closing.notes.mindText') },
        ]}
      />
    </>
  );
}

/**
 * "Delete now" under Log out, with its line and the dialog that asks once (S1-E13-16, board J18).
 *
 * @returns the line, the button and, once pressed, the dialog
 */
function DeleteNowBlock({ signedInRecently }: { signedInRecently: boolean }) {
  const { t } = useAccountDeletionTranslation();
  const [isDialogOpen, setIsDialogOpen] = useState(cameBackToConfirm);
  return (
    <>
      <p className="m-0 type-meta text-ink-muted">{t('closing.nowText')}</p>
      <Button
        size="lg"
        variant="destructive"
        className="w-full"
        onClick={() => setIsDialogOpen(true)}
      >
        <ActionIcon name="bin" size={20} />
        {t('confirm.deleteNow')}
      </Button>
      {isDialogOpen && (
        <DeleteAccountDialog
          isOpen
          isClosing
          canDeleteNow
          deletionDays={0}
          signedInRecently={signedInRecently}
          onClose={() => setIsDialogOpen(false)}
        />
      )}
    </>
  );
}

/** The card: the heading, the state box, the unused account's line and the two buttons. */
function ClosingCard({
  deleteAfter,
  reason,
  signedInRecently,
  canDeleteNow,
}: ClosingAccountPageProps) {
  const { t, i18n } = useAccountDeletionTranslation();
  const navigate = useNavigate();
  const keep = useCancelAccountDeletion();
  const date = formatLocalDate(new Date(deleteAfter), i18n.language);
  const logOut = async () => {
    await signOutHere(await requireClient());
    void navigate('/');
  };
  return (
    <>
      <h2 id="closing-heading" className="m-0 type-title">
        {t('closing.heading')}
      </h2>
      <JoinState
        icon="clock"
        title={t('closing.stateTitle', { date })}
        text={t('closing.stateText')}
      />
      {/* Only an unused account learns here that downloading doesn't keep it. */}
      {reason === 'unused' && (
        <p className="m-0 type-body text-ink-muted">{t('closing.unusedChoices')}</p>
      )}
      {keep.isError && <Notice tone="error">{t('closing.keepFailed')}</Notice>}
      <div className="flex flex-col gap-3">
        <Button
          size="lg"
          className="w-full"
          disabled={keep.isPending}
          onClick={() => keep.mutate()}
        >
          {t('closing.keep')}
        </Button>
        <Button size="lg" variant="secondary" className="w-full" onClick={() => void logOut()}>
          {t('closing.logOut')}
        </Button>
        {canDeleteNow && <DeleteNowBlock signedInRecently={signedInRecently} />}
      </div>
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the closing-account page
 */
export function ClosingAccountPage(account: ClosingAccountPageProps) {
  const { t } = useAccountDeletionTranslation();
  return (
    <JoinBand
      intro={<ClosingIntro deleteAfter={account.deleteAfter} reason={account.reason} />}
      card={<ClosingCard {...account} />}
      cardLabel={t('closing.heading')}
      below={
        <Suspense fallback={null}>
          <DownloadMyDataSection hidesStoriesBlock />
        </Suspense>
      }
    />
  );
}
