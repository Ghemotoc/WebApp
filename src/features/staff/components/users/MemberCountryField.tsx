/**
 * MemberCountryField: the country a member's account belongs to, and for Canada and the United
 * States the province or state, because some have age rules of their own (ADMIN-EDIT, REGION-1).
 *
 * Who shows it: MemberDetailForm, for the country detail. What it calls: useAgeRules (which
 * provinces and states have a rule) and onChange with the place as one value ("CA-QC"), which the
 * form sends to the database with the reason.
 */
import { useTranslation } from 'react-i18next';

import { Select, type SelectOption } from '@/components/ui/Select';
import { useAgeRules } from '@/features/auth/hooks/useAgeRules';
import { countryName } from '@/features/safety/lib/countries';
import { unknownRegion } from '@/lib/age-rules';
import { countryCodes } from '@/lib/country-codes';

import {
  placeFromValue,
  placeToValue,
  regionalRulesOf,
  startingRegion,
} from '../../lib/memberPlace';

/**
 * The countries, named and sorted in the page's language.
 *
 * @param language - the page's language
 * @returns the options
 */
function countryOptions(language: string): SelectOption[] {
  const collator = new Intl.Collator(language);
  return countryCodes
    .map((code) => ({ value: code, label: countryName(code, language) }))
    .sort((first, second) => collator.compare(first.label, second.label));
}

/**
 * Renders the country drop-down and, where it matters, the province or state.
 *
 * @param props.id - the country field's ID
 * @param props.label - the country field's label
 * @param props.value - the place as one value ("CA-QC")
 * @param props.onChange - called with the new place
 * @returns the one or two drop-downs
 */
export function MemberCountryField({
  id,
  label,
  value,
  onChange,
}: {
  id: string;
  label: string;
  value: string;
  onChange: (value: string) => void;
}) {
  const { t, i18n } = useTranslation('staff');
  const rules = useAgeRules().data ?? [];
  const place = placeFromValue(value);
  // Only provinces and states with an age rule of their own are kept; the rest share one choice.
  const regionOptions = regionalRulesOf(rules, place.countryCode).map((rule) => ({
    value: rule.regionCode,
    label: rule.regionCode === unknownRegion ? t('users.details.regionNotKnown') : rule.regionName,
  }));
  return (
    <>
      <Select
        id={id}
        label={label}
        isLabelVisible
        placement="form"
        value={place.countryCode}
        onChange={(countryCode) =>
          onChange(placeToValue({ countryCode, regionCode: startingRegion(rules, countryCode) }))
        }
        options={countryOptions(i18n.language)}
      />
      {regionOptions.length > 0 && (
        <Select
          id={`${id}-region`}
          label={t('users.details.region')}
          isLabelVisible
          placement="form"
          value={place.regionCode}
          onChange={(regionCode) => onChange(placeToValue({ ...place, regionCode }))}
          options={[...regionOptions, { value: '', label: t('users.details.regionOther') }]}
        />
      )}
    </>
  );
}
