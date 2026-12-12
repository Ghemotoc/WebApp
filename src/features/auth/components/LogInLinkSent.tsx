/**
 * LogInLinkSent: "Check your email" after "Email me a link" (SOCIAL-2, board H05b).
 *
 * The card says where the link went (in words that are the same whether or not an account
 * exists), that it works once for an hour on any device, then "Send it again" (after a 60-second
 * wait), "Use a code instead" (the same email carries the code, so nothing new is sent) and
 * "Back to log in".
 * Who shows it: SignInPage, while the form's step is 'link_sent'. What it calls: the form's
 * emailLink() and showStep().
 */
import { Button } from '@/components/ui/Button';
import { JoinState } from '@/components/ui/JoinState';

import type { useSignInForm } from '../hooks/useSignInForm';
import { useSecondsLeft } from '../hooks/useSecondsLeft';
import { minutesAndSeconds, resendWaitSeconds } from '../lib/logInCode';

import { SignInMessage } from './SignInMessage';
import { useAuthTranslation } from '@/features/auth/registerAuthTranslations';

/** What the card needs. */
interface LogInLinkSentProps {
  form: ReturnType<typeof useSignInForm>;
  /** False while email codes are switched off (email_code_login): no "Use a code instead". */
  isCodeLoginOn: boolean;
}

/**
 * Renders the card's inside.
 *
 * @returns the heading, the state box and the actions
 */
export function LogInLinkSent({ form, isCodeLoginOn }: LogInLinkSentProps) {
  const { t } = useAuthTranslation();
  const resendAt = form.sentAt === null ? null : form.sentAt + resendWaitSeconds * 1000;
  const secondsLeft = useSecondsLeft(resendAt);
  const sendAgainLabel =
    secondsLeft > 0
      ? t('signIn.linkCard.sendAgainIn', { time: minutesAndSeconds(secondsLeft) })
      : t('signIn.linkCard.sendAgain');
  return (
    <>
      <h2 className="m-0 type-title">{t('signIn.linkCard.heading')}</h2>
      <JoinState
        icon="mail"
        isDone
        title={t('signIn.linkCard.stateTitle')}
        text={t('signIn.linkCard.stateText', { email: form.email.trim() })}
      />
      <SignInMessage message={form.message} />
      <div className="flex flex-wrap items-center gap-4">
        <Button
          variant="secondary"
          disabled={form.isBusy || secondsLeft > 0}
          onClick={() => void form.emailLink()}
        >
          {sendAgainLabel}
        </Button>
        {isCodeLoginOn && (
          <Button variant="text" onClick={() => form.showStep('code')}>
            {t('signIn.linkCard.useCode')}
          </Button>
        )}
      </div>
      <p className="m-0 type-meta text-ink-muted">{t('signIn.linkCard.spam')}</p>
      <Button variant="text" className="self-start" onClick={() => form.showStep('form')}>
        {t('signIn.linkCard.back')}
      </Button>
    </>
  );
}
