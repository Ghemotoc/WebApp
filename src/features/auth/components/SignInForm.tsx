/**
 * SignInForm: the log-in form, board 2.2 (story S1-E2-05).
 *
 * Email, password (with Show / Hide), "Forgot your password?", the message after a try, "Log in"
 * and, under it, the ways in by email: "Email me a link" and "Email me a code" side by side
 * (SOCIAL-2, board H05; stacked on narrow screens), or the one "Email me a log-in link" while
 * email codes are switched off (email_code_login). Both need only the email field.
 * Who shows it: SignInPage. What it calls: useSignInForm's actions.
 */
import type { FormEvent } from 'react';
import { Link } from 'react-router';

import { Button } from '@/components/ui/Button';
import { TextInput } from '@/components/ui/TextInput';

import type { useSignInForm } from '../hooks/useSignInForm';

import { PasswordInput } from './PasswordInput';
import { SignInMessage } from './SignInMessage';
import { useAuthTranslation } from '@/features/auth/registerAuthTranslations';

/**
 * Renders the form.
 *
 * @param props.form - useSignInForm's result
 * @param props.isCodeLoginOn - true while "Email me a code" is switched on
 * @returns the form
 */
export function SignInForm({
  form,
  isCodeLoginOn,
}: {
  form: ReturnType<typeof useSignInForm>;
  isCodeLoginOn: boolean;
}) {
  const { t } = useAuthTranslation();

  /** "Log in" submits the form. */
  function handleSubmit(event: FormEvent) {
    event.preventDefault();
    void form.logIn();
  }

  return (
    <form
      noValidate
      aria-label={t('signIn.formLabel')}
      className="flex flex-col gap-4"
      onSubmit={handleSubmit}
    >
      <TextInput
        id="sign-in-email"
        type="email"
        autoComplete="email"
        label={t('signIn.email')}
        value={form.email}
        onChange={(event) => form.setEmail(event.target.value)}
      />
      <div className="flex flex-col gap-1">
        <PasswordInput
          id="sign-in-password"
          autoComplete="current-password"
          label={t('signIn.password')}
          value={form.password}
          onChange={(event) => form.setPassword(event.target.value)}
        />
        <Link
          to="/forgot-password"
          className="inline-flex min-h-11 items-center self-start type-body text-link underline"
        >
          {t('signIn.forgot')}
        </Link>
      </div>
      <SignInMessage message={form.message} />
      <Button type="submit" size="lg" disabled={form.isBusy}>
        {form.isBusy ? t('signIn.submitting') : t('signIn.submit')}
      </Button>
      <EmailMeButtons form={form} isCodeLoginOn={isCodeLoginOn} />
    </form>
  );
}

/**
 * The ways in without a password. With email codes on (flag email_code_login): "Email me a link"
 * and "Email me a code" side by side, stacked under 400 px (board H05, DESIGN V75); otherwise the
 * one "Email me a log-in link" button.
 *
 * @param props.form - the log-in form's state
 * @param props.isCodeLoginOn - whether the email_code_login flag is on
 * @returns one or two quiet buttons
 */
function EmailMeButtons({
  form,
  isCodeLoginOn,
}: {
  form: ReturnType<typeof useSignInForm>;
  isCodeLoginOn: boolean;
}) {
  const { t } = useAuthTranslation();
  if (!isCodeLoginOn) {
    return (
      <Button
        variant="secondary"
        size="lg"
        disabled={form.isBusy}
        onClick={() => void form.emailLink()}
      >
        {t('signIn.sendLink')}
      </Button>
    );
  }
  return (
    <div className="grid grid-cols-1 gap-3 min-[400px]:grid-cols-2">
      <Button variant="secondary" disabled={form.isBusy} onClick={() => void form.emailLink()}>
        {t('signIn.emailMeLink')}
      </Button>
      <Button variant="secondary" disabled={form.isBusy} onClick={() => void form.emailCode()}>
        {t('signIn.emailMeCode')}
      </Button>
    </div>
  );
}
