/**
 * NewSupportRequestPage: /support/new, "Ask for help" (story S1-E11-13 criterion 1, the in-app
 * channel; bundle ADMIN-2h1).
 *
 * What it is about, a subject and a message; once sent, the ticket number and a link to it. A
 * line points to 112 and to Report, because a ticket never replaces a report (the story's legal
 * note: the report form stays the contact point for illegal content). Since NEWLOOK-12b it is
 * board J20 inside Settings' frame (SupportFrame, the trail "Settings / Account / Support
 * requests / Ask for help"): the title and one meta line, the form in an Isabelline box with each
 * label above its field and Send then Cancel on the left (DoD, design books item 8), and the 112
 * and Report note under it in the kit's `.notice` box.
 * Who shows it: the router. What it calls: useNewSupportRequest.
 */
import { useState, type FormEvent } from 'react';
import { Link } from 'react-router';

import { ButtonRow } from '@/components/ui/ButtonRow';
import { BoxNote } from '@/components/ui/BoxNote';
import { Button } from '@/components/ui/Button';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { Select } from '@/components/ui/Select';
import { TextInput } from '@/components/ui/TextInput';
import { Textarea } from '@/components/ui/Textarea';
import { SettingsPageHead } from '@/components/ui/SettingsPageHead';
import { useSession } from '@/features/auth/hooks/useSession';
import { useMissingField } from '@/lib/forms/useMissingField';

import { supportLimits, ticketCategories, type TicketCategory } from '../api/supportTickets';
import { useNewSupportRequest } from '../hooks/useMySupport';
import { useSupportTranslation } from '../registerSupportTranslations';

import { SignedOutLine } from './SignedOutLine';
import { SupportFrame } from './SupportFrame';

/**
 * What shows once the request is sent: the number and the way to the ticket.
 *
 * @returns the notice
 */
function SentNotice({ ticketNumber }: { ticketNumber: number }) {
  const { t } = useSupportTranslation();
  return (
    <Notice tone="success">
      {t('new.sent', { number: ticketNumber })}{' '}
      <Link to={`/support/${String(ticketNumber)}`} className="font-semibold underline">
        {t('new.open')}
      </Link>
    </Notice>
  );
}

/**
 * Cancel and Send, at the end of the form, as on the board.
 *
 * @returns the row
 */
function SendRow({ isSending }: { isSending: boolean }) {
  const { t } = useSupportTranslation();
  return (
    <ButtonRow>
      <Button type="submit" disabled={isSending}>
        {isSending ? t('new.sending') : t('new.send')}
      </Button>
      <Link to="/support" className={buttonClassName({ variant: 'secondary' })}>
        {t('new.cancel')}
      </Link>
    </ButtonRow>
  );
}

/**
 * The form.
 *
 * @returns the form, or the confirmation once sent
 */
function NewRequestForm() {
  const { t } = useSupportTranslation();
  const [category, setCategory] = useState<TicketCategory>('other');
  const [subject, setSubject] = useState('');
  const [body, setBody] = useState('');
  const request = useNewSupportRequest();
  // Design books item 9: Send stays pressable and says what is missing beside each field.
  const missingSubject = useMissingField(subject.trim() === '', 'support-subject');
  const missingBody = useMissingField(body.trim() === '', 'support-body');
  if (request.ticketNumber !== null) return <SentNotice ticketNumber={request.ticketNumber} />;

  /** Sends once both fields have words; otherwise says which one is missing. */
  function handleSubmit(event: FormEvent) {
    event.preventDefault();
    if (!missingSubject.isReadyToSend()) return;
    if (!missingBody.isReadyToSend()) return;
    request.send({ subject: subject.trim(), body: body.trim(), category });
  }

  return (
    <form
      noValidate
      onSubmit={handleSubmit}
      className="flex min-w-0 flex-col gap-4 rounded-card bg-surface px-6 py-6"
    >
      <Select
        id="support-category"
        label={t('new.category')}
        isLabelVisible
        isLabelAbove
        placement="form"
        value={category}
        onChange={(value) => setCategory(value as TicketCategory)}
        options={ticketCategories.map((value) => ({ value, label: t(`categories.${value}`) }))}
      />
      <TextInput
        id="support-subject"
        label={t('new.subject')}
        maxLength={supportLimits.subject}
        errorMessage={missingSubject.isShown ? t('new.missingSubject') : undefined}
        value={subject}
        onChange={(event) => setSubject(event.target.value)}
      />
      <Textarea
        id="support-body"
        label={t('new.body')}
        hint={t('new.bodyHint')}
        rows={7}
        maxLength={supportLimits.body}
        errorMessage={missingBody.isShown ? t('new.missingBody') : undefined}
        value={body}
        onChange={(event) => setBody(event.target.value)}
      />
      <div aria-live="polite">
        {request.failure !== null && (
          <Notice tone="error">
            {t(`failures.${request.failure}`, { minutes: request.waitMinutes ?? 60 })}
          </Notice>
        )}
      </div>
      <SendRow isSending={request.isSending} />
    </form>
  );
}

/**
 * The note under the form (kit `.notice`, board J20): 112 for danger, and Report for anything
 * seen here, because a request never replaces a report (the story's legal note).
 *
 * @returns the box
 */
function SafetyNote() {
  const { t } = useSupportTranslation();
  return (
    <BoxNote>
      <strong className="font-semibold">{t('new.safetyHeading')}</strong> {t('new.safety')}
    </BoxNote>
  );
}

/**
 * Renders the page.
 *
 * @returns the screen
 */
export function NewSupportRequestPage() {
  const { t } = useSupportTranslation();
  const { userId, isKnown } = useSession();
  return (
    <SupportFrame documentTitle={t('new.documentTitle')} current={t('new.title')}>
      <SettingsPageHead title={t('new.title')}>
        <p className="m-0 type-meta text-ink-muted">{t('new.intro')}</p>
      </SettingsPageHead>
      {isKnown && userId === null && <SignedOutLine />}
      {isKnown && userId !== null && <NewRequestForm />}
      <SafetyNote />
    </SupportFrame>
  );
}
