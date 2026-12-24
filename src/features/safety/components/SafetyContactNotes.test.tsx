/**
 * Tests for the contacts on the public report page (story S1-E10-24; Nora, SAFETY, night check of
 * 23 Dec 2026): the country a person picks stays picked, there is one country list, and a country
 * without an emergency number says to call the local one first.
 */
import { fireEvent, render, screen } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';

import { AppProviders } from '@/app/AppProviders';
import { createI18n } from '@/lib/i18n';

import type { SafetyContact, SafetyContactKind } from '../api/safetyContacts';

import { SafetyContactNotes } from './SafetyContactNotes';
import { SafetyContactsBlock } from './SafetyContactsBlock';

/** One contact; a number of null means that it has only a link. */
function contact(
  kind: SafetyContactKind,
  label: string,
  phoneNumber: string | null,
): SafetyContact {
  return {
    id: label,
    kind,
    position: 1,
    label,
    phoneNumber,
    link: 'https://example.org',
    openingHours: null,
    openingHoursRo: null,
    lastCheckedOn: '2026-12-01',
  };
}

/** Made-up contacts: the US has both lines, India only a link, Ireland only a helpline. */
const contactsByCountry: Record<string, SafetyContact[]> = {
  US: [contact('emergency', 'US emergency', '911'), contact('child_helpline', 'US line', '555')],
  IN: [contact('csam_hotline', 'Indian hotline', null)],
  IE: [contact('child_helpline', 'Irish line', '777')],
};

vi.mock('../hooks/useVisitorCountry', () => ({
  useVisitorCountry: () => ({ countryCode: 'US', isKnown: true }),
}));
vi.mock('../hooks/useSafetyContacts', () => ({
  useSafetyContacts: (countryCode: string | null) => {
    const contacts = contactsByCountry[countryCode ?? ''] ?? [];
    return { contacts, isLoading: false, hasNone: contacts.length === 0, loadFailed: false };
  },
}));

const localEmergency = 'Call the local emergency number.';

/** Picks a country in the one country list. */
function pick(countryCode: string) {
  fireEvent.change(screen.getByRole('combobox', { name: 'Wrong country?' }), {
    target: { value: countryCode },
  });
}

describe('the contacts on the report page', () => {
  it('shows the picked country’s contacts, even without a phone line, and keeps one country list', () => {
    render(
      <AppProviders i18n={createI18n('en')}>
        <SafetyContactNotes />
      </AppProviders>,
    );
    expect(screen.getByText('911')).toBeInTheDocument();
    expect(screen.queryByText(localEmergency)).not.toBeInTheDocument();
    pick('IN');
    expect(screen.getByText(/Contacts for India/)).toBeInTheDocument();
    expect(screen.queryByText('911')).not.toBeInTheDocument();
    expect(screen.getByRole('combobox')).toHaveValue('IN');
    expect(screen.getByText(localEmergency)).toBeInTheDocument();
  });

  it('says to call the local emergency number before a helpline', () => {
    render(
      <AppProviders i18n={createI18n('en')}>
        <SafetyContactNotes />
      </AppProviders>,
    );
    pick('IE');
    const line = screen.getByText(localEmergency);
    const helpline = screen.getByText('777');
    expect(line.compareDocumentPosition(helpline)).toBe(Node.DOCUMENT_POSITION_FOLLOWING);
  });
});

describe('the contacts in the report dialog and on the contact page', () => {
  it('says to call the local emergency number only where we have none', () => {
    render(
      <AppProviders i18n={createI18n('en')}>
        <SafetyContactsBlock />
      </AppProviders>,
    );
    expect(screen.queryByText(localEmergency)).not.toBeInTheDocument();
    pick('IN');
    expect(screen.getByText(localEmergency)).toBeInTheDocument();
    pick('US');
    expect(screen.queryByText(localEmergency)).not.toBeInTheDocument();
  });
});
