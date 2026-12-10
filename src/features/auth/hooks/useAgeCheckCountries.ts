/**
 * useAgeCheckCountries: the countries where joining needs an age check first, and whether that
 * check runs yet (DOB-1; Robert, 9 Dec 2026: Didit only in the UK, Australia and Brazil until
 * revenue; 10 Dec 2026: sign-up from those countries closed until Didit is live).
 *
 * Who calls it: SignUpPage, which puts the answer in the sign-up context.
 * What it calls: useFeatureFlags (date_of_birth_rules, didit_live) and usePublicSettings
 * (age_check_countries). The database applies the same rule again (is_age_check_country_closed()).
 * What it returns: the countries (empty while date_of_birth_rules is off, as in the database) and
 * isAgeCheckLive.
 */
import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';
import { usePublicSettings } from '@/features/flags/hooks/usePublicSettings';

/** The decided list, used while the setting loads (the migration's default). */
const decidedAgeCheckCountries = ['GB', 'AU', 'BR'] as const;

/**
 * Reads the switches and the list.
 *
 * @returns ageCheckCountries (two-letter codes) and isAgeCheckLive
 */
export function useAgeCheckCountries(): {
  ageCheckCountries: readonly string[];
  isAgeCheckLive: boolean;
} {
  const flags = useFeatureFlags();
  const { wordsOf } = usePublicSettings();
  // Off until the new look's switch-over: no country is treated differently before then.
  const areDateRulesOn = flags.isOn('date_of_birth_rules', false);
  const countries = wordsOf('age_check_countries', decidedAgeCheckCountries);
  return {
    ageCheckCountries: areDateRulesOn ? countries : [],
    isAgeCheckLive: flags.isOn('didit_live', false),
  };
}
