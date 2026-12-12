/**
 * NewMailPage: /moderator-mail/new, "Write to the moderators" (story S1-E10-11; board ModMailNew in
 * the liquid glass redesign, bundle G8c; user stories bundle 10, board J23).
 *
 * Board J23 (NEWLOOK-12b): inside Settings' frame (MailFrame, Privacy and safety open), the title
 * and lead, then the form in one box: the linked decision (when there is one) as a lilac note,
 * Subject, Message, Send and Cancel, and the line saying a suspended account can still write and
 * that formal appeals go through Reports and decisions (linked). When opened from a
 * decision (?decision=S-000012) the message is linked to it, so the team sees which decision it
 * is about. The thread lands in the team's one shared inbox, never with one moderator
 * (criterion 1). Once sent, the page shows the reference and a link to the thread.
 * Send stays pressable; pressed with a field empty, it says which one beside it and puts the
 * focus there (design books item 9). Send comes first, then Cancel (item 8).
 * Who shows it: the router. What it calls: useSendMail, MailFrame, SettingsPageHead, BoxNote.
 */
import { useState, type FormEvent } from 'react';
import { Trans } from 'react-i18next';
import { Link, useSearchParams } from 'react-router';

import { BoxNote } from '@/components/ui/BoxNote';
import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { SettingsPageHead } from '@/components/ui/SettingsPageHead';
import { TextInput } from '@/components/ui/TextInput';
import { Textarea } from '@/components/ui/Textarea';
import { useSession } from '@/features/auth/hooks/useSession';
import { useMissingField } from '@/lib/forms/useMissingField';

import { mailLimits } from '../api/moderatorMail';
import { useSendMail } from '../hooks/useMyMail';
import { useMailTranslation } from '../registerMailTranslations';

import { MailFrame } from './MailFrame';

/** A decision reference from the address, or null when it doesn't look like one. */
function decisionFrom(value: string | null): string | null {
  return value !== null && /^S-\d{6}$/.test(value) ? value : null;
}

/**
 * What shows once the message is sent: the reference and the way to the thread.
 *
 * @returns the notice
 */
function SentNotice({ reference }: { reference: string }) {
  const { t } = useMailTranslation();
  return (
    <Notice tone="success">
      {t('new.sent', { reference })}{' '}
      <Link to={`/moderator-mail/${reference}`} className="font-semibold underline">
        {t('new.open')}
      </Link>
    </Notice>
  );
}

/**
 * The line under the buttons: writing works while suspended, and formal appeals go through
 * Reports and decisions (linked).
 *
 * @returns the line
 */
function SuspendedNote() {
  const { t } = useMailTranslation();
  return (
    <p className="m-0 type-meta text-ink-muted">
      <Trans
        t={t}
        i18nKey="new.suspendedNote"
        components={{ reports: <Link to="/my-reports" className="text-link underline" /> }}
      />
    </p>
  );
}

/**
 * The form.
 *
 * @returns the form, or the confirmation once sent
 */
function NewMailForm({ decision }: { decision: string | null }) {
  const { t } = useMailTranslation();
  const [subject, setSubject] = useState('');
  const [body, setBody] = useState('');
  const mail = useSendMail();
  // Design books item 9: Send stays pressable and says what is missing beside each field.
  const missingSubject = useMissingField(subject.trim() === '', 'mail-subject');
  const missingBody = useMissingField(body.trim() === '', 'mail-body');
  if (mail.reference !== null) return <SentNotice reference={mail.reference} />;

  /** Sends once both fields have words; otherwise says which one is missing. */
  function handleSubmit(event: FormEvent) {
    event.preventDefault();
    if (!missingSubject.isReadyToSend()) return;
    if (!missingBody.isReadyToSend()) return;
    mail.send({ subject: subject.trim(), body: body.trim(), statementReference: decision });
  }

  return (
    <form
      noValidate
      onSubmit={handleSubmit}
      className="flex min-w-0 flex-col gap-4 rounded-card bg-surface px-6 py-6"
    >
      {decision !== null && (
        <BoxNote tone="lilac">{t('new.about', { reference: decision })}</BoxNote>
      )}
      <TextInput
        id="mail-subject"
        label={t('new.subject')}
        maxLength={mailLimits.subject}
        errorMessage={missingSubject.isShown ? t('new.missingSubject') : undefined}
        value={subject}
        onChange={(event) => setSubject(event.target.value)}
      />
      <Textarea
        id="mail-body"
        label={t('new.body')}
        hint={t('new.bodyHint')}
        rows={7}
        maxLength={mailLimits.body}
        errorMessage={missingBody.isShown ? t('new.missingBody') : undefined}
        value={body}
        onChange={(event) => setBody(event.target.value)}
      />
      <div aria-live="polite">
        {mail.failure !== null && (
          <Notice tone="error">
            {t(`failures.${mail.failure}`, { minutes: mail.waitMinutes ?? 60 })}
          </Notice>
        )}
      </div>
      <SendRow isSending={mail.isSending} />
      <SuspendedNote />
    </form>
  );
}

/**
 * Send, then Cancel (design books item 8: main button first, on the left).
 *
 * @param props.isSending - true while the mail is on its way; Send is off only then
 * @returns the row
 */
function SendRow({ isSending }: { isSending: boolean }) {
  const { t } = useMailTranslation();
  return (
    <ButtonRow>
      <Button type="submit" disabled={isSending}>
        {isSending ? t('new.sending') : t('new.send')}
      </Button>
      <Link to="/moderator-mail" className={buttonClassName({ variant: 'secondary' })}>
        {t('new.cancel')}
      </Link>
    </ButtonRow>
  );
}

/**
 * Renders the page.
 *
 * @returns the screen
 */
export function NewMailPage() {
  const { t } = useMailTranslation();
  const { userId, isKnown } = useSession();
  const [searchParams] = useSearchParams();
  return (
    <MailFrame documentTitle={t('new.documentTitle')} current={t('new.title')}>
      <SettingsPageHead title={t('new.title')}>
        <p className="m-0 type-meta text-ink-muted">{t('new.intro')}</p>
      </SettingsPageHead>
      {isKnown && userId === null && (
        <p className="m-0 text-ink-muted">
          {t('signedOut')}{' '}
          <Link to="/sign-in" className="text-link underline">
            {t('logIn')}
          </Link>
        </p>
      )}
      {isKnown && userId !== null && (
        <NewMailForm decision={decisionFrom(searchParams.get('decision'))} />
      )}
    </MailFrame>
  );
}
