/**
 * AgeRefusal: what sign-up says when the age rules refuse someone (story S1-E2-02).
 *
 * Under 13 (decided 17 Oct 2026, canvas comment): "Sorry, you can't create an account right now.
 * We don't keep anything you typed. You can try again once you turn 13." No device or IP block.
 * Under 18 while adults_only is on (the March test, decided 17 Oct 2026, 12:44): a kind note that
 * the test is for invited adults (copy accepted with the epic plan, 19:43).
 * Too young for the country the person chose (MARKETS-1; Australia blocks under-16s): "{{productName}}
 * isn't open to under-16s in Australia yet."
 * By the time this shows, the form's answers have been cleared and nothing was sent.
 * Who uses it: SignUpCardBody, in place of the form.
 */
import { Link } from 'react-router';

import type { AgeRefusalReason } from '../hooks/useSignUpForm';
import { useAuthTranslation } from '@/features/auth/registerAuthTranslations';

/** What the refusal needs. */
interface AgeRefusalProps {
  reason: AgeRefusalReason;
  /** The chosen country's code, named in the under_market_age message. */
  country: string | null;
  /** The age below which nobody may join there, named in the same message. */
  minimumAge: number;
}

/**
 * The refusal's sentence.
 *
 * @param props - the refusal's reason, country and minimum age
 * @returns the sentence, in the interface language
 */
function useRefusalText({ reason, country, minimumAge }: AgeRefusalProps): string {
  const { t, i18n } = useAuthTranslation();
  if (reason === 'under_13') return t('signUp.refusal.under13');
  if (reason === 'adults_only') return t('signUp.refusal.adultsOnly');
  const countryName =
    country === null
      ? t('signUp.refusal.yourCountry')
      : (new Intl.DisplayNames([i18n.language], { type: 'region' }).of(country) ?? country);
  return t('signUp.refusal.underMarketAge', { country: countryName, age: minimumAge });
}

/**
 * Renders the refusal.
 *
 * @returns an alert with the reason and a link to who can join
 */
export function AgeRefusal(props: AgeRefusalProps) {
  const { t } = useAuthTranslation();
  const text = useRefusalText(props);
  return (
    <div role="alert" className="flex flex-col gap-3 border-t-[3px] border-destructive pt-4">
      <h3 className="m-0 font-heading type-heading font-bold text-ink-heading">
        {t('signUp.refusal.heading')}
      </h3>
      <p className="m-0 text-ink-muted">{text}</p>
      <Link to="/legal/terms" className="self-start text-link underline hover:text-link-hover">
        {t('signUp.refusal.readWhoCanJoin')}
      </Link>
    </div>
  );
}
