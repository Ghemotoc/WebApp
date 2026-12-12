/**
 * GuardianLinkForm: the parent or guardian route (DIDIT-1b; board H20b, Robert 11 Dec 2026, 11:30
 * UTC: a 13-year-old may have no ID of their own). The parent's or guardian's email and the
 * language of the email, then Send link; once sent, "Sent to …", "The link works for 14 days.",
 * Send again and Change email. "Not for me" from the other side shows here too.
 *
 * Who shows it: AgeProofPage, with "A parent's or guardian's" chosen.
 * What it calls: sendGuardianLink() (api/ageProof.ts, POST /api/age-proof/guardian-link), then
 * onSent so the age check is read again. Refusals (the account's own email, a wrong address,
 * again within a minute) show in words beside the email.
 */
import { useState, type FormEvent } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { JoinState } from '@/components/ui/JoinState';
import { Notice } from '@/components/ui/Notice';
import { SegmentedControl } from '@/components/ui/SegmentedControl';
import { TextInput } from '@/components/ui/TextInput';
import { requireClient } from '@/features/account/hooks/useMyNames';

import {
  ageProofLanguages,
  guardianLinkRequestSchema,
  type AgeProofLanguage,
  type GuardianLinkFailure,
  type GuardianLinkRequest,
} from '../../../schemas/ageProof';
import type { AgeProofState } from '../api/ageCheck';
import { GuardianLinkError, sendGuardianLink } from '../api/ageProof';
import { useAgeProofTranslation } from '../registerAgeProofTranslations';

/** What the form needs. */
export interface GuardianLinkFormProps {
  guardian: AgeProofState['guardian'];
  onSent: () => Promise<unknown>;
}

/**
 * The language the email starts in: the interface's, when it is one the email is written in.
 *
 * @returns en or ro
 */
function startLanguage(interfaceLanguage: string): AgeProofLanguage {
  return ageProofLanguages.find((code) => interfaceLanguage.startsWith(code)) ?? 'ro';
}

/**
 * The email and language fields with Send link.
 *
 * @returns the form
 */
function LinkForm(props: {
  isSending: boolean;
  failure: GuardianLinkFailure | null;
  onSend: (request: GuardianLinkRequest) => void;
}) {
  const { t, i18n } = useAgeProofTranslation();
  const [email, setEmail] = useState('');
  const [language, setLanguage] = useState<AgeProofLanguage>(startLanguage(i18n.language));
  const [isEmailWrong, setIsEmailWrong] = useState(false);
  const shownFailure = isEmailWrong ? 'invalid' : props.failure;

  /** Checks the email here first, then asks our server. */
  function submit(event: FormEvent) {
    event.preventDefault();
    const parsed = guardianLinkRequestSchema.safeParse({ guardianEmail: email, language });
    setIsEmailWrong(!parsed.success);
    if (parsed.success) props.onSend(parsed.data);
  }

  return (
    <form noValidate onSubmit={submit} className="flex flex-col gap-4">
      <p className="m-0 type-body text-ink">{t('guardianLink.intro')}</p>
      <TextInput
        id="age-proof-guardian-email"
        type="email"
        autoComplete="off"
        label={t('guardianLink.emailLabel')}
        value={email}
        errorMessage={
          shownFailure === null ? undefined : t(`guardianLink.failures.${shownFailure}`)
        }
        onChange={(event) => setEmail(event.target.value)}
      />
      <SegmentedControl
        legend={t('guardianLink.languageLegend')}
        isLegendVisible
        name="age-proof-guardian-language"
        options={ageProofLanguages.map((code) => ({
          value: code,
          label: t(`languages.${code}`),
          lang: code,
        }))}
        value={language}
        onChange={setLanguage}
      />
      <Button type="submit" size="hero" className="w-full" disabled={props.isSending}>
        {props.isSending ? t('guardianLink.sending') : t('guardianLink.send')}
      </Button>
    </form>
  );
}

/**
 * The sent state (board H20b): "Sent to …", then Send again and Change email.
 *
 * @returns the block
 */
function LinkSent(props: {
  email: string;
  failure: GuardianLinkFailure | null;
  isSending: boolean;
  onSendAgain: () => void;
  onChangeEmail: () => void;
}) {
  const { t } = useAgeProofTranslation();
  return (
    <div className="flex flex-col gap-4">
      <JoinState
        icon="mail"
        title={t('guardianLink.sentTitle', { email: props.email })}
        text={t('guardianLink.sentText')}
        isDone
      />
      {props.failure === null ? null : (
        <Notice tone="error">{t(`guardianLink.failures.${props.failure}`)}</Notice>
      )}
      <ButtonRow>
        <Button variant="secondary" disabled={props.isSending} onClick={props.onSendAgain}>
          {t('guardianLink.sendAgain')}
        </Button>
        <Button variant="text" onClick={props.onChangeEmail}>
          {t('guardianLink.changeEmail')}
        </Button>
      </ButtonRow>
    </div>
  );
}

/**
 * Renders the form, or the sent state with Send again and Change email.
 *
 * @returns the route's block
 */
export function GuardianLinkForm({ guardian, onSent }: GuardianLinkFormProps) {
  const { t } = useAgeProofTranslation();
  const { i18n } = useTranslation();
  const [lastRequest, setLastRequest] = useState<GuardianLinkRequest | null>(null);
  const [isChanging, setIsChanging] = useState(false);
  const [failure, setFailure] = useState<GuardianLinkFailure | null>(null);
  const [isSending, setIsSending] = useState(false);

  /** Sends one link; a refusal shows in words. */
  async function send(request: GuardianLinkRequest) {
    setIsSending(true);
    setFailure(null);
    try {
      await sendGuardianLink(await requireClient(), request);
      setLastRequest(request);
      setIsChanging(false);
      await onSent();
    } catch (error: unknown) {
      setFailure(error instanceof GuardianLinkError ? error.failure : 'unavailable');
    } finally {
      setIsSending(false);
    }
  }

  const waitingEmail = guardian?.status === 'sent' ? guardian.email : null;
  if (isChanging || waitingEmail === null) {
    return (
      <>
        {guardian?.status === 'declined' ? (
          <Notice tone="info">{t('guardianLink.declined', { email: guardian.email })}</Notice>
        ) : null}
        <LinkForm
          isSending={isSending}
          failure={failure}
          onSend={(request) => void send(request)}
        />
      </>
    );
  }
  // Send again goes to the same address, in the language last picked (or the interface's).
  const again = lastRequest ?? {
    guardianEmail: waitingEmail,
    language: startLanguage(i18n.language),
  };
  return (
    <LinkSent
      email={waitingEmail}
      failure={failure}
      isSending={isSending}
      onSendAgain={() => void send(again)}
      onChangeEmail={() => setIsChanging(true)}
    />
  );
}
