/**
 * A member's place as staff see and correct it: the country, with the province or state after a
 * dash when it has an age rule of its own ("CA-QC"), or "not known" ("CA-ZZ") (REGION-1).
 *
 * Who uses it: MemberDetails (the row) and MemberCountryField (the drop-downs). The database reads
 * the same form in member_country_problem() and write_member_detail()
 * (…_region1_sign_up_region.sql) and checks it again.
 */
import { unknownRegion, type AgeRule } from '@/lib/age-rules';

/** A country and its region; the region is '' when none is kept. */
export interface MemberPlace {
  countryCode: string;
  regionCode: string;
}

/**
 * Reads a place from its one-text form.
 *
 * @param value - "CA-QC", "CA" or ''
 * @returns the country and the region
 */
export function placeFromValue(value: string): MemberPlace {
  const [countryCode = '', regionCode = ''] = value.split('-');
  return { countryCode, regionCode };
}

/**
 * Writes a place in its one-text form.
 *
 * @param place - the country and the region
 * @returns "CA-QC", or "CA" without a region
 */
export function placeToValue(place: MemberPlace): string {
  return place.regionCode === '' ? place.countryCode : `${place.countryCode}-${place.regionCode}`;
}

/**
 * The rules of a country's provinces or states, "not known" included.
 *
 * @param rules - every age rule
 * @param countryCode - the country
 * @returns its regional rules, empty for a country with one rule
 */
export function regionalRulesOf(rules: readonly AgeRule[], countryCode: string): AgeRule[] {
  return rules.filter((rule) => rule.countryCode === countryCode && rule.regionCode !== '');
}

/**
 * The region a newly picked country starts with: "not known" where the country has it, so the
 * strictest ages apply until staff pick the province or state.
 *
 * @param rules - every age rule
 * @param countryCode - the country picked
 * @returns 'ZZ', or '' for a country with one rule
 */
export function startingRegion(rules: readonly AgeRule[], countryCode: string): string {
  const hasUnknown = regionalRulesOf(rules, countryCode).some(
    (rule) => rule.regionCode === unknownRegion,
  );
  return hasUnknown ? unknownRegion : '';
}
