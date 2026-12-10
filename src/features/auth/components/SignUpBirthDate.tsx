/**
 * SignUpBirthDate: the date of birth on the sign-up form with the sign-up's own lines (DOB-1;
 * boards H01d and H01e, canvas Version 40 copy).
 *
 * Under the three boxes and the board's "A false date of birth closes the account.":
 * - H01d: "Under 16: a parent or guardian approves next." once the date makes the person younger
 *   than the chosen country's consent age (16 in Romania; the number comes from the country's
 *   rule, never a fixed joining age: Version 42 public copy rule);
 * - H01e: "UK law asks for an age check: a selfie or an ID, after joining." for the UK, Australia
 *   and Brazil once the age check runs (didit_live);
 * - the inline "Sorry, you can't create an account right now." alert when the age rules refuse;
 *   pressing "Join free" then shows the full reason and clears the form (AgeRefusal).
 * Who uses it: SignUpForm.
 * What it calls: DateOfBirthField and the age rule of the chosen country (src/lib/age-rules.ts).
 */
import { ageRuleOutcome } from '@/lib/age-rules';

import type { useSignUpForm } from '../hooks/useSignUpForm';

import { DateOfBirthField } from './DateOfBirthField';
import { useAuthTranslation } from '@/features/auth/registerAuthTranslations';

/** The countries whose age-check line the locale files hold (age_check_countries' default). */
const countriesWithAgeCheckLine = ['GB', 'AU', 'BR'];

/** What the field needs. */
interface SignUpBirthDateProps {
  form: ReturnType<typeof useSignUpForm>;
  /** The age-check countries and whether the check runs yet, from the sign-up context. */
  ageCheckCountries: readonly string[];
  isAgeCheckLive: boolean;
}

/**
 * Which country's age-check line to show, if any.
 *
 * @param country - the chosen country
 * @param props - the age-check countries and the didit_live flag
 * @returns the country code, or null
 */
function ageCheckLineCountry(country: string, props: SignUpBirthDateProps): string | null {
  const code = country.toUpperCase();
  const isListed = props.ageCheckCountries.includes(code);
  if (!props.isAgeCheckLive || !isListed || !countriesWithAgeCheckLine.includes(code)) return null;
  return code;
}

/**
 * Renders the field with its lines.
 *
 * @returns the fieldset
 */
export function SignUpBirthDate(props: SignUpBirthDateProps) {
  const { t } = useAuthTranslation();
  const { answers, setField, problems, ageOutcome, ageRule, exactAge } = props.form;
  // The parent step: below the chosen country's consent age, but old enough to join there.
  const needsParent = ageOutcome === 'ok' && ageRuleOutcome(ageRule, exactAge) === 'consent_needed';
  const lineCountry = ageCheckLineCountry(answers.country, props);
  const isRefused = ageOutcome === 'under_13' || ageOutcome === 'adults_only';
  return (
    <DateOfBirthField
      idPrefix="sign-up"
      value={answers}
      problem={problems.birthDay}
      onChange={(part, value) => setField(part, value)}
    >
      {needsParent && ageRule !== undefined && (
        <p className="m-0 type-meta text-ink-muted">
          {t('signUp.birthDate.parentNext', { age: ageRule.parentalConsentBelow })}
        </p>
      )}
      {lineCountry !== null && (
        <p className="m-0 type-meta text-ink-muted">
          {t(`signUp.birthDate.ageCheckLine.${lineCountry}`)}
        </p>
      )}
      {isRefused && (
        <p
          role="alert"
          className="m-0 rounded-card bg-panel px-4 py-3 type-body font-semibold text-destructive"
        >
          {t('signUp.refusal.heading')}
        </p>
      )}
    </DateOfBirthField>
  );
}
