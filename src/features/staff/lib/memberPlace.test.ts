/**
 * Tests for a member's place in one value, as staff see and correct it (REGION-1). The database
 * side is pgTAP 565.
 */
import { describe, expect, it } from 'vitest';

import type { AgeRule } from '@/lib/age-rules';

import { placeFromValue, placeToValue, regionalRulesOf, startingRegion } from './memberPlace';

/** The two fields these helpers read; the rest of a rule doesn't matter here. */
const rules = [
  { countryCode: 'CA', regionCode: '' },
  { countryCode: 'CA', regionCode: 'QC' },
  { countryCode: 'CA', regionCode: 'ZZ' },
  { countryCode: 'RO', regionCode: '' },
] as AgeRule[];

describe('a member’s place', () => {
  it('reads and writes the country with its province, and the country alone', () => {
    expect(placeFromValue('CA-QC')).toEqual({ countryCode: 'CA', regionCode: 'QC' });
    expect(placeFromValue('RO')).toEqual({ countryCode: 'RO', regionCode: '' });
    expect(placeToValue({ countryCode: 'CA', regionCode: 'QC' })).toBe('CA-QC');
    expect(placeToValue({ countryCode: 'RO', regionCode: '' })).toBe('RO');
  });

  it('starts a newly picked country at "not known" only where it has provinces with rules', () => {
    expect(startingRegion(rules, 'CA')).toBe('ZZ');
    expect(startingRegion(rules, 'RO')).toBe('');
    expect(regionalRulesOf(rules, 'CA')).toHaveLength(2);
  });
});
