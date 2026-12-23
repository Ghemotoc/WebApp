/**
 * Tests for the country field in a member's details (ADMIN-EDIT, REGION-1): the province or state
 * shows only for a country that has rules for them, and a new country starts at "not known".
 */
import { fireEvent, render, screen } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { AppProviders } from '@/app/AppProviders';
import { useAgeRules } from '@/features/auth/hooks/useAgeRules';
import { createI18n } from '@/lib/i18n';

import { registerStaffTranslations } from '../../registerStaffTranslations';

import { MemberCountryField } from './MemberCountryField';

vi.mock('@/features/auth/hooks/useAgeRules', () => ({ useAgeRules: vi.fn() }));

/** Shows the field with this place and gives the function that hears changes. */
function showField(value: string) {
  const onChange = vi.fn();
  // The staff pages' own texts arrive with them, so the test adds them too.
  const i18n = createI18n('en');
  registerStaffTranslations(i18n);
  render(
    <AppProviders i18n={i18n}>
      <MemberCountryField id="country" label="New value" value={value} onChange={onChange} />
    </AppProviders>,
  );
  return onChange;
}

beforeEach(() => {
  vi.mocked(useAgeRules).mockReturnValue({
    data: [
      { countryCode: 'CA', regionCode: '', regionName: '' },
      { countryCode: 'CA', regionCode: 'QC', regionName: 'Quebec' },
      { countryCode: 'CA', regionCode: 'ZZ', regionName: 'Province not known' },
    ],
  } as unknown as ReturnType<typeof useAgeRules>);
});

describe('MemberCountryField', () => {
  it('asks no province for a country with one rule', () => {
    showField('RO');
    expect(screen.queryByLabelText('Province or state')).not.toBeInTheDocument();
  });

  it('starts Canada at "not known", so the strictest ages apply until staff pick', () => {
    const onChange = showField('RO');
    fireEvent.change(screen.getByLabelText('New value'), { target: { value: 'CA' } });
    expect(onChange).toHaveBeenCalledWith('CA-ZZ');
  });

  it('picks a province with its own rule, or the country’s usual ages', () => {
    const onChange = showField('CA-ZZ');
    const region = screen.getByLabelText('Province or state');
    expect(region).toHaveDisplayValue('province or state not known');
    fireEvent.change(region, { target: { value: 'QC' } });
    expect(onChange).toHaveBeenCalledWith('CA-QC');
    fireEvent.change(region, { target: { value: '' } });
    expect(onChange).toHaveBeenLastCalledWith('CA');
  });
});
