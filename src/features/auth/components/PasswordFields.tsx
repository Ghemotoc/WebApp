/**
 * PasswordFields: the one "Password" field on Join (story S1-E2-01; board H01d, join layout brief
 * of 12 Dec 2026).
 *
 * The field has a Show / Hide button (PasswordInput), so there is no second copy to type: the
 * board drops "Confirm password", and "Email me a log-in link instead" moved to Log in, where
 * "Email me a link" and "Email me a code" live (board H05; Robert, 12 Dec 2026, 07:34 UTC).
 * Rules: at least 10 characters, pasting allowed (no blocking of paste or of password managers:
 * WCAG 2.2, 3.3.8), checked against leaked passwords on submit. One line under the field: the
 * rule while it is empty, then the strength line (PASSWORD-1; Robert, 12 Nov 2026).
 * Who uses it: SignUpForm.
 */
import { PasswordInput } from './PasswordInput';
import { PasswordStrengthMeter } from './PasswordStrengthMeter';
import { useAuthTranslation } from '@/features/auth/registerAuthTranslations';

/** What the field needs from the form. */
interface PasswordFieldsProps {
  password: string;
  passwordProblem?: string;
  onPasswordChange: (value: string) => void;
}

/**
 * Renders the password field with its hint or strength line.
 *
 * @returns the field
 */
export function PasswordFields({
  password,
  passwordProblem,
  onPasswordChange,
}: PasswordFieldsProps) {
  const { t } = useAuthTranslation();
  return (
    <div className="flex flex-col gap-1">
      <PasswordInput
        id="sign-up-password"
        autoComplete="new-password"
        label={t('signUp.password.label')}
        hint={password === '' ? t('signUp.password.hint') : undefined}
        errorMessage={passwordProblem === undefined ? undefined : t(passwordProblem)}
        value={password}
        onChange={(event) => onPasswordChange(event.target.value)}
      />
      <PasswordStrengthMeter password={password} id="sign-up-password-strength" />
    </div>
  );
}
