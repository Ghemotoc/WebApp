/**
 * SafetyContactsBlock: "Is someone in danger right now?", the emergency number, the children's
 * helpline, where to report child sexual abuse material and, where one exists, a youth crisis
 * line, for the reader's country (story S1-E10-13a; board NoticeForm 7.3 and the ModCase
 * safeguarding panel).
 *
 * Which country: the account's (from the connection at sign-up) when signed in, the connection's
 * when signed out (useVisitorCountry); "Wrong country?" offers every covered country, Romania
 * first (decided 23 Oct 2026, Q9b).
 * It is the full warm box with each contact's kind, hours and official site.
 * Who shows it: ReportDialog (S1-E10-01) and the contact page (/legal/contact, Q9d). What it shows
 * inside: SafetyContactsSection and CountryPicker.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { useVisitorCountry } from '../hooks/useVisitorCountry';
import { registerSafetyTranslations } from '../registerSafetyTranslations';

import { CountryPicker } from './CountryPicker';
import { SafetyContactsSection } from './SafetyContactsSection';

/**
 * Renders the block.
 *
 * @returns the section with its heading, the contacts and the country picker
 */
export function SafetyContactsBlock() {
  const { i18n } = useTranslation();
  registerSafetyTranslations(i18n);
  const visitor = useVisitorCountry();
  const [chosenCountry, setChosenCountry] = useState<string | null>(null);
  return (
    <SafetyContactsSection
      countryCode={chosenCountry ?? visitor.countryCode}
      isCountryKnown={visitor.isKnown}
      isCompact={false}
    >
      <CountryPicker chosen={chosenCountry} onChoose={setChosenCountry} />
    </SafetyContactsSection>
  );
}
