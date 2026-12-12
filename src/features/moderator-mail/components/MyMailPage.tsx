/**
 * MyMailPage: /moderator-mail, a member's messages with the moderation team (story S1-E10-11;
 * DSA art. 12: one place to reach the moderators; board ModMail in the liquid glass redesign,
 * bundle G8c; user stories bundle 10, board J22).
 *
 * Board J22 (NEWLOOK-12b): inside Settings' frame (MailFrame, Privacy and safety open), the title
 * with "Write to the moderators" beside it and the lead under them, the threads as rows in one box
 * with an Open each, then a note for people without an account pointing to the public report form
 * and Contact us. Signed-out visitors are asked to log in.
 * Who shows it: the router; My reports and Settings link here.
 * What it calls: useMyMail, MailFrame, SettingsPageHead, MailThreadRows.
 */
import { Trans } from 'react-i18next';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { SettingsPageHead } from '@/components/ui/SettingsPageHead';
import { useSession } from '@/features/auth/hooks/useSession';

import { useMyMail } from '../hooks/useMyMail';
import { useMailTranslation } from '../registerMailTranslations';

import { MailFrame } from './MailFrame';
import { MailThreadRows } from './MailThreadRows';

/**
 * The threads for a signed-in person.
 *
 * @returns the rows, a line when there are none, a wait or an error
 */
function SignedInList() {
  const { t } = useMailTranslation();
  const mail = useMyMail(true);
  if (mail.isError) return <Notice tone="error">{t('list.loadFailed')}</Notice>;
  if (mail.isPending) return <PagePlaceholder shape="people" isInsidePage />;
  if (mail.data.length === 0) {
    return (
      <p className="m-0 rounded-card bg-surface px-6 py-4 text-ink-muted">{t('list.empty')}</p>
    );
  }
  return <MailThreadRows threads={mail.data} />;
}

/**
 * The title with "Write to the moderators" beside it for a signed-in person, and the lead.
 *
 * @param props.isSignedIn - true to show the button
 * @returns the header
 */
function MailHeader({ isSignedIn }: { isSignedIn: boolean }) {
  const { t } = useMailTranslation();
  const write = isSignedIn ? (
    <Link to="/moderator-mail/new" className={buttonClassName({ variant: 'primary' })}>
      {t('list.write')}
    </Link>
  ) : undefined;
  return (
    <SettingsPageHead title={t('list.title')} action={write}>
      <p className="m-0 type-meta text-ink-muted">{t('list.intro')}</p>
    </SettingsPageHead>
  );
}

/**
 * The board's last line: where people without an account can go instead.
 *
 * @returns the note, with its two links
 */
function NoAccountNote() {
  const { t } = useMailTranslation();
  return (
    <p className="m-0 type-meta text-ink-muted">
      <Trans
        t={t}
        i18nKey="list.noAccount"
        components={{
          report: <Link to="/report" className="text-link underline" />,
          contact: <Link to="/contact" className="text-link underline" />,
        }}
      />
    </p>
  );
}

/**
 * Renders the page.
 *
 * @returns the screen
 */
export function MyMailPage() {
  const { t } = useMailTranslation();
  const { userId, isKnown } = useSession();
  const isSignedIn = isKnown && userId !== null;
  return (
    <MailFrame documentTitle={t('list.documentTitle')}>
      <MailHeader isSignedIn={isSignedIn} />
      {isKnown && userId === null && (
        <p className="m-0 text-ink-muted">
          {t('signedOut')}{' '}
          <Link to="/sign-in" className="text-link underline">
            {t('logIn')}
          </Link>
        </p>
      )}
      {isSignedIn && <SignedInList />}
      <NoAccountNote />
    </MailFrame>
  );
}
