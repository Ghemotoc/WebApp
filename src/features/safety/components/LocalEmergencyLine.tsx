/**
 * LocalEmergencyLine: "Call the local emergency number.", for a country whose emergency number we
 * don't have (S1-E10-13a; since S1-E10-24 also when the country has other contacts).
 *
 * Who shows it: SafetyContactsSection and SafetyContactNotes, always before any contact.
 * What it calls: nothing.
 */
import { useTranslation } from 'react-i18next';

/**
 * Renders the line in the big heading type.
 *
 * @returns the paragraph
 */
export function LocalEmergencyLine() {
  const { t } = useTranslation('safety');
  return (
    <p className="m-0 font-heading type-heading font-bold text-ink-heading">
      {t('block.fallbackCall')}
    </p>
  );
}
