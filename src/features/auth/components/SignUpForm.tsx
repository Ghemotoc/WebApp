/**
 * SignUpForm: the sign-up form, board 2.1 (story S1-E2-01).
 *
 * Fields (S1-E2-01 criterion 1): email; a password typed twice, or "Email me a log-in link
 * instead"; the full date of birth (DOB-1, SignUpBirthDate, boards H01d and H01e); and
 * acceptance of the current terms with consent to the privacy notice. No country is asked: it comes
 * from the connection (AUD-2; Robert, 12 Dec 2026, Terms of use 1.1).
 * The username comes after the password, as board H01 orders the card (AUDIT-2), with the same
 * live "is it free?" check as setup (Robert, 25 Oct 2026: chosen with the password, so the account
 * has a name from the start); the pen name
 * stays optional and comes in setup or Settings (S1-E2-04). When the person joins the waiting
 * list (no invite code), "write, read or both" and the news opt-in come before the terms
 * (WaitlistFields, WAITLIST-1); the email field is SignUpEmailField. Under "Join free", the
 * Google, Apple and Microsoft buttons (SocialSignUp, S1-E2-09) show only while the social_login
 * flag is on.
 * What it calls: useSignUpForm (checks, the leaked-password check, Supabase Auth). Once the link
 * is sent, the parent shows CheckYourEmail instead.
 * Who uses it: SignUpPage.
 */
import type { FormEvent } from 'react';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { HandleField } from '@/features/account/components/HandleField';
import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';
import type { HandleOutcome } from '@/features/account/lib/nameRules';

import type { SignUpFailure } from '../api/signUp';
import type { useSignUpForm } from '../hooks/useSignUpForm';

import { PasswordFields } from './PasswordFields';
import { SignUpBirthDate } from './SignUpBirthDate';
import { SignUpEmailField } from './SignUpEmailField';
import { SocialSignUp } from './SocialSignUp';
import { TermsCheckbox } from './TermsCheckbox';
import { WaitlistFields } from './WaitlistFields';
import { useAuthTranslation } from '@/features/auth/registerAuthTranslations';

/** The message key for each way a sign-up can fail. */
const failureMessages: Record<SignUpFailure, string> = {
  refused: 'signUp.errors.refused',
  disposable_email: 'signUp.errors.disposableEmail',
  staff_email: 'signUp.errors.staffEmail',
  weak_password: 'signUp.errors.weakPassword',
  too_many_attempts: 'signUp.errors.tooManyAttempts',
  unreachable: 'signUp.errors.unreachable',
};

/** What the form needs: the state from useSignUpForm. */
interface SignUpFormProps {
  form: ReturnType<typeof useSignUpForm>;
  /** The age-check countries (DOB-1), empty until date_of_birth_rules is on. */
  ageCheckCountries: readonly string[];
  /** The didit_live flag. */
  isAgeCheckLive: boolean;
}

/**
 * Renders the form.
 *
 * @returns the form with its fields, the failure message and the submit button
 */
export function SignUpForm({ form, ageCheckCountries, isAgeCheckLive }: SignUpFormProps) {
  const { t } = useAuthTranslation();
  const { answers, setField, problems } = form;
  // Off in March: the buttons appear only once the providers are set up (S1-E2-09).
  const isSocialLoginOn = useFeatureFlags().isOn('social_login', false);

  /** Sends the form without reloading the page. */
  function handleSubmit(event: FormEvent) {
    event.preventDefault();
    void form.submit();
  }

  return (
    <form
      aria-label={t('signUp.formLabel')}
      noValidate
      onSubmit={handleSubmit}
      className="flex flex-col gap-4"
    >
      <SignUpEmailField form={form} />
      <PasswordFields
        method={answers.method}
        password={answers.password}
        confirmPassword={answers.confirmPassword}
        passwordProblem={problems.password}
        confirmProblem={problems.confirmPassword}
        onMethodChange={(method) => setField('method', method)}
        onPasswordChange={(value) => setField('password', value)}
        onConfirmChange={(value) => setField('confirmPassword', value)}
      />
      <HandleField
        id="sign-up-handle"
        value={answers.handle}
        onChange={(value) => setField('handle', value)}
        currentHandle={null}
        savedOutcome={(problems.handle as HandleOutcome | undefined) ?? null}
        waitingDays={0}
        hint={t('signUp.handleHint')}
      />
      <SignUpBirthDate
        form={form}
        ageCheckCountries={ageCheckCountries}
        isAgeCheckLive={isAgeCheckLive}
      />
      {form.joinsWaitlist && <WaitlistFields form={form} />}
      <TermsCheckbox
        isChecked={answers.acceptsTerms}
        problem={problems.acceptsTerms}
        onChange={(value) => setField('acceptsTerms', value)}
      />
      {form.failure !== null && <Notice tone="error">{t(failureMessages[form.failure])}</Notice>}
      <Button type="submit" size="xl" disabled={form.isSending}>
        {form.isSending ? t('signUp.submitting') : t('signUp.submit')}
      </Button>
      {isSocialLoginOn && <SocialSignUp form={form} />}
    </form>
  );
}
