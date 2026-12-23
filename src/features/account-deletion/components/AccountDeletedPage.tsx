/**
 * AccountDeletedPage: /account-deleted, what a person sees after Delete now (story S1-E13-16; board
 * J18c-AccountDeleted).
 *
 * On the joining band: "Deleted." with its line and two notes (what stays, what is kept for the law)
 * at the left; at the right the card with the green done round, which says whether the email that
 * confirms it left, and "Done", which opens the home page. The words are the same for everyone and
 * true for everyone, also when something must be kept for a while.
 * Opened again later, or by anyone who didn't just delete an account, it goes to the home page
 * (lib/justDeleted.ts keeps the username only in this tab's memory).
 * Who shows it: the router, loaded when opened. What it calls: readJustDeleted, JoinBand and its parts.
 */
import { useState } from 'react';
import { Link, Navigate } from 'react-router';

import { JoinBand } from '@/components/ui/JoinBand';
import { JoinBandTitle } from '@/components/ui/JoinBandTitle';
import { JoinNotes } from '@/components/ui/JoinNotes';
import { JoinState } from '@/components/ui/JoinState';
import { buttonClassName } from '@/components/ui/buttonStyles';

import { readJustDeleted, type JustDeleted } from '../lib/justDeleted';
import { useAccountDeletionTranslation } from '../registerAccountDeletionTranslations';

/** The band's words at the left: the title, the line and the two notes. */
function DeletedIntro() {
  const { t } = useAccountDeletionTranslation();
  return (
    <>
      <JoinBandTitle lines={[t('deleted.title')]} lead={t('deleted.lead')} />
      <JoinNotes
        notes={[
          { title: t('deleted.notes.staysTitle'), text: t('deleted.notes.staysText') },
          { title: t('deleted.notes.lawTitle'), text: t('deleted.notes.lawText') },
        ]}
      />
    </>
  );
}

/** The card: the heading, the done round with its two lines and Done. */
function DeletedCard({ handle, emailSent }: JustDeleted) {
  const { t } = useAccountDeletionTranslation();
  return (
    <>
      <h2 id="account-deleted-heading" className="m-0 type-title">
        {t('deleted.heading')}
      </h2>
      <JoinState
        icon="check"
        isDone
        title={t('deleted.stateTitle', { handle })}
        text={t(emailSent ? 'deleted.emailSent' : 'deleted.emailNotSent')}
      />
      <Link to="/" className={buttonClassName({ size: 'lg' }, 'w-full')}>
        {t('deleted.done')}
      </Link>
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the page, or a redirect to the home page when nothing was just deleted
 */
export function AccountDeletedPage() {
  const { t } = useAccountDeletionTranslation();
  // Read once, so the page doesn't change while it is open.
  const [deleted] = useState(readJustDeleted);
  if (deleted === null) return <Navigate to="/" replace />;
  return (
    <>
      <title>{t('deleted.heading')}</title>
      <JoinBand
        intro={<DeletedIntro />}
        card={<DeletedCard {...deleted} />}
        cardLabel={t('deleted.heading')}
      />
    </>
  );
}
