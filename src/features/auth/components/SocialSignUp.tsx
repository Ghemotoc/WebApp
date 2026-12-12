/**
 * SocialSignUp: the bottom of the sign-up form, "or join with" Google, Apple or Microsoft
 * (story S1-E2-09; board Main.dc.html, "Social sign-up: replaces the password only"; board H01d).
 *
 * A provider only replaces the password: the full date of birth, the username and the terms on
 * the form above are still needed (criterion 1; DOB-1), because Google, Apple and Microsoft don't
 * tell us how old someone is. The line under the buttons says so: Robert's "We will still ask you
 * to confirm your birthday" (12 Dec 2026), written around the full date of birth and without
 * "your" (COPY-1). It replaced a line about the year of birth and the age check.
 * Who shows it: SignUpForm, while the social_login flag is on.
 * What it calls: useSignUpForm's continueWith(), which checks the answers and leaves for the
 * provider.
 */

import type { useSignUpForm } from '../hooks/useSignUpForm';

import { OrDivider } from './OrDivider';
import { SocialButtons } from './SocialButtons';
import { useAuthTranslation } from '@/features/auth/registerAuthTranslations';

/**
 * Renders the divider, the buttons and the age line.
 *
 * @param props.form - useSignUpForm's result
 * @returns the provider part of the form
 */
export function SocialSignUp({ form }: { form: ReturnType<typeof useSignUpForm> }) {
  const { t } = useAuthTranslation();
  return (
    <>
      <OrDivider label={t('social.orSignUpWith')} />
      <SocialButtons
        look="row"
        groupLabel={t('social.signUpGroup')}
        isBusy={form.isSending}
        onChoose={(provider) => void form.continueWith(provider)}
      />
      <p className="m-0 flex items-start gap-3 type-body leading-[1.55] text-ink-muted">
        {/* An information icon: status icons stay ordinary icons (DoD design rules). */}
        <svg
          width="16"
          height="16"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          strokeWidth="2"
          strokeLinecap="round"
          strokeLinejoin="round"
          aria-hidden="true"
          className="mt-1 flex-none text-link"
        >
          <circle cx="12" cy="12" r="10" />
          <path d="M12 16v-4" />
          <path d="M12 8h.01" />
        </svg>
        <span>{t('social.ageLine')}</span>
      </p>
    </>
  );
}
