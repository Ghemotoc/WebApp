/**
 * LogInCodeStep: "Type the code" after "Email me a code" (SOCIAL-2, boards H05c and H05d).
 *
 * Six boxes (one input, SixDigitCodeInput); the sixth digit logs in at once. A wrong code keeps
 * the digits and gives the boxes the danger edge; an expired one clears them and makes "Send a
 * new code" the main button. Five wrong codes pause logging in for 15 minutes, like wrong
 * passwords (SignInMessage's pause message). The words are the same whether or not an account
 * exists.
 * Who shows it: SignInPage, while the form's step is 'code'. What it calls: useLogInCode, and the
 * form's showStep() for "Email me a link instead" (the same email carries the link) and "Back to
 * log in".
 */
import { useEffect } from 'react';

import { Button } from '@/components/ui/Button';
import { FieldProblem } from '@/components/ui/FieldProblem';

import { useLogInCode, type LogInCodeMessage } from '../hooks/useLogInCode';
import type { useSignInForm } from '../hooks/useSignInForm';
import { useSecondsLeft } from '../hooks/useSecondsLeft';
import { minutesAndSeconds, resendWaitSeconds } from '../lib/logInCode';

import { SignInMessage } from './SignInMessage';
import { SixDigitCodeInput } from './SixDigitCodeInput';
import { useAuthTranslation } from '@/features/auth/registerAuthTranslations';

/** The id of the line under the boxes. */
const problemId = 'log-in-code-problem';

/** The line under the boxes for each code problem, by kind. */
const problemKeys: Partial<Record<LogInCodeMessage['kind'], string>> = {
  wrong_code: 'signIn.codeCard.wrong',
  expired_code: 'signIn.codeCard.expired',
  code_missing: 'signIn.codeCard.missing',
};

/** The results SignInMessage words itself; the code problems sit under the boxes instead. */
const otherMessageKinds = new Set<LogInCodeMessage['kind']>([
  'paused',
  'banned',
  'too_many_attempts',
  'unreachable',
]);

/** The results SignInMessage shows for the code card. */
type OtherMessage = Extract<
  LogInCodeMessage,
  { kind: 'paused' | 'banned' | 'too_many_attempts' | 'unreachable' }
>;

/** What the card needs. */
interface LogInCodeStepProps {
  form: ReturnType<typeof useSignInForm>;
  /** Called once the code logs the person in. */
  onSignedIn: () => void;
}

/**
 * Renders the card's inside.
 *
 * @returns the heading, the boxes and the actions
 */
export function LogInCodeStep({ form, onSignedIn }: LogInCodeStepProps) {
  const { t } = useAuthTranslation();
  const codeCard = useLogInCode({
    email: form.email,
    sentAt: form.sentAt ?? 0,
    onResent: form.noteResent,
  });
  const message = codeCard.message;

  // Logged in: leave the page the way a password log-in does.
  useEffect(() => {
    if (message?.kind === 'signed_in') onSignedIn();
  }, [message, onSignedIn]);

  return (
    <>
      <h2 className="m-0 type-title">{t('signIn.codeCard.heading')}</h2>
      <p className="m-0 type-body text-ink">
        {t('signIn.codeCard.sentTo', { email: form.email.trim() })}
      </p>
      <CodeForm codeCard={codeCard} />
      <CodeActions form={form} codeCard={codeCard} />
      <p className="m-0 type-meta text-ink-muted">{t('signIn.codeCard.paste')}</p>
      <Button variant="text" className="self-start" onClick={() => form.showStep('form')}>
        {t('signIn.codeCard.back')}
      </Button>
    </>
  );
}

/** The code card's state, from useLogInCode(). */
type CodeCard = ReturnType<typeof useLogInCode>;

/**
 * The six boxes, the line under them and the main button. Once the code has expired, the main
 * button sends a new one (board H05d).
 *
 * @param props.codeCard - the code card's state
 * @returns the form
 */
function CodeForm({ codeCard }: { codeCard: CodeCard }) {
  const { t } = useAuthTranslation();
  const message = codeCard.message;
  const problemKey = message === null ? undefined : problemKeys[message.kind];
  const isExpired = message?.kind === 'expired_code';
  return (
    <form
      noValidate
      className="flex flex-col gap-4"
      onSubmit={(event) => {
        event.preventDefault();
        void (isExpired ? codeCard.resend() : codeCard.logIn());
      }}
    >
      <div className="flex flex-col gap-2">
        <SixDigitCodeInput
          id="log-in-code"
          label={t('signIn.codeCard.label')}
          value={codeCard.code}
          onChange={codeCard.changeCode}
          problemId={problemKey === undefined ? undefined : problemId}
        />
        <FieldProblem id={problemId} isShown={problemKey !== undefined}>
          {problemKey === undefined ? null : t(problemKey)}
        </FieldProblem>
      </div>
      <CodeMessage message={message} />
      <Button type="submit" size="lg" disabled={codeCard.isBusy}>
        {isExpired ? t('signIn.codeCard.newCode') : codeButtonLabel(t, codeCard.isBusy)}
      </Button>
    </form>
  );
}

/**
 * "Send a new code" (waits 60 seconds after each email, counting down) and "Email me a link
 * instead". The resend button hides once the code has expired, because the main button does it.
 *
 * @param props.form - the log-in form's state, for its send time and showStep()
 * @param props.codeCard - the code card's state
 * @returns the row of quiet actions
 */
function CodeActions({ form, codeCard }: { form: LogInCodeStepProps['form']; codeCard: CodeCard }) {
  const { t } = useAuthTranslation();
  const resendAt = form.sentAt === null ? null : form.sentAt + resendWaitSeconds * 1000;
  const secondsLeft = useSecondsLeft(resendAt);
  const isExpired = codeCard.message?.kind === 'expired_code';
  const newCodeLabel =
    secondsLeft > 0
      ? t('signIn.codeCard.newCodeIn', { time: minutesAndSeconds(secondsLeft) })
      : t('signIn.codeCard.newCode');
  return (
    <div className="flex flex-wrap items-center gap-4">
      {!isExpired && (
        <Button
          variant="secondary"
          disabled={codeCard.isBusy || secondsLeft > 0}
          onClick={() => void codeCard.resend()}
        >
          {newCodeLabel}
        </Button>
      )}
      <Button variant="text" onClick={() => form.showStep('link_sent')}>
        {t('signIn.codeCard.useLink')}
      </Button>
    </div>
  );
}

/**
 * The main button's words while it waits or not.
 *
 * @param t - the translator
 * @param isBusy - true while the code is being checked
 * @returns "Log in" or "Logging in…"
 */
function codeButtonLabel(t: (key: string) => string, isBusy: boolean): string {
  return isBusy ? t('signIn.codeCard.submitting') : t('signIn.codeCard.submit');
}

/**
 * The messages that aren't about the code itself (a pause, a ban, too many tries, no
 * connection), in the log-in page's own words.
 *
 * @param props.message - the last try's result
 * @returns the message box, or nothing
 */
function CodeMessage({ message }: { message: LogInCodeMessage | null }) {
  if (!isOtherMessage(message)) return null;
  return <SignInMessage message={message} />;
}

/**
 * Whether SignInMessage words this result (a pause, a ban, too many tries, no connection).
 *
 * @param message - the last try's result
 * @returns true for the kinds SignInMessage shows
 */
function isOtherMessage(message: LogInCodeMessage | null): message is OtherMessage {
  return message !== null && otherMessageKinds.has(message.kind);
}
