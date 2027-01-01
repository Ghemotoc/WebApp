/**
 * Tests for the support contacts on a safeguarding case (story S1-E10-25; Nora, SAFETY, night check
 * of 23 Dec 2026): another country's numbers never show, and a list without an emergency number
 * says to find the local one first.
 */
import { render, screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';

import { AppProviders } from '@/app/AppProviders';
import { createI18n } from '@/lib/i18n';

import type { SupportContact, SupportContacts } from '../api/safeguarding';
import { registerModerationTranslations } from '../registerModerationTranslations';

import { SupportContactsList } from './SupportContactsList';

/** One contact; a number of null means that it has only a link. */
function contact(kind: string, label: string, phoneNumber: string | null): SupportContact {
  return { kind, label, phoneNumber, link: 'https://example.org', openingHours: null, note: null };
}

/** Draws the list in English. */
function show(contacts: SupportContacts) {
  const i18n = createI18n('en');
  registerModerationTranslations(i18n);
  render(
    <AppProviders i18n={i18n}>
      <SupportContactsList contacts={contacts} />
    </AppProviders>,
  );
}

const directories = [
  contact('child_helpline', 'Child helplines of the world', null),
  contact('csam_hotline', 'Hotlines of the world', null),
];
const findNumber = 'Find the local emergency number for the message to the person.';

describe('the support contacts on a safeguarding case', () => {
  it('shows the contacts of the person’s country', () => {
    show({
      countryCode: 'IE',
      isFallback: false,
      language: null,
      contacts: [contact('emergency', 'Irish emergency', '999')],
    });
    expect(screen.getByText('Support contacts for the person (IE)')).toBeInTheDocument();
    expect(screen.queryByText(findNumber)).not.toBeInTheDocument();
  });

  it('says to find the local emergency number when the country has no contacts', () => {
    show({ countryCode: 'IS', isFallback: true, language: null, contacts: directories });
    expect(screen.getByText('Support contacts for the person (IS)')).toBeInTheDocument();
    expect(screen.getByText(findNumber)).toBeInTheDocument();
    expect(screen.getByText(/No contacts for this country yet/)).toBeInTheDocument();
    expect(screen.getByText('Hotline for sexual images of children')).toBeInTheDocument();
  });

  it('says that the country isn’t known when the account has none', () => {
    show({ countryCode: null, isFallback: true, language: null, contacts: directories });
    expect(screen.getByText(/country not known/)).toBeInTheDocument();
    expect(screen.getByText(/The account has no country/)).toBeInTheDocument();
    expect(screen.getByText(findNumber)).toBeInTheDocument();
  });
});
