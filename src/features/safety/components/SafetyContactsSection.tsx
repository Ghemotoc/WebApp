/**
 * SafetyContactsSection: "Is someone in danger right now?" and the contacts of one given country
 * (story S1-E10-13a; split from SafetyContactsBlock in S1-E10-24, so the page that already has a
 * country list can pass its choice in).
 *
 * A country with contacts but no emergency number starts with "Call the local emergency number."
 * (S1-E10-24). A country with no row shows that line and the two international directories (country
 * code ZZ: Child Helpline International and INHOPE, Q9c), and the gap is noted for staff
 * (useSafetyContacts). Numbers come only from the database.
 * Who shows it: SafetyContactsBlock, with a country list inside, and SafetyContactNotes, for a
 * country without a phone line. What it calls: useSafetyContacts.
 */
import type { ReactNode } from 'react';
import { useTranslation } from 'react-i18next';

import { useSafetyContacts } from '../hooks/useSafetyContacts';
import { countryName } from '../lib/countries';
import { hasEmergencyNumber } from '../lib/emergencyNumber';

import { LocalEmergencyLine } from './LocalEmergencyLine';
import { SafetyContactCompactRow, SafetyContactRow } from './SafetyContactRow';
import { dateLocaleFor } from '../../../lib/romania-time';

/**
 * The country's contacts: the full rows under "Contacts for Romania…", or the compact lines with
 * that note under them in the small meta size, as on board J11.
 *
 * @returns the note and the list
 */
function CountryContactList({
  contacts,
  countryCode,
  isCompact,
}: {
  contacts: ReturnType<typeof useSafetyContacts>['contacts'];
  countryCode: string;
  isCompact: boolean;
}) {
  const { t, i18n } = useTranslation('safety');
  // "Call the local emergency number." stands first when we don't have the number (S1-E10-24).
  const emergencyLine = hasEmergencyNumber(contacts) ? null : <LocalEmergencyLine />;
  const note = t('block.forCountry', { country: countryName(countryCode, i18n.language) });
  if (isCompact) {
    return (
      <>
        {emergencyLine}
        <ul className="m-0 flex list-none flex-col gap-2 p-0">
          {contacts.map((contact) => (
            <SafetyContactCompactRow key={contact.id} contact={contact} />
          ))}
        </ul>
        <p className="m-0 type-meta text-ink-muted">{note}</p>
      </>
    );
  }
  return (
    <>
      {emergencyLine}
      <p className="m-0 type-body text-ink-muted">{note}</p>
      <ul className="m-0 list-none p-0">
        {contacts.map((contact) => (
          <SafetyContactRow key={contact.id} contact={contact} />
        ))}
      </ul>
    </>
  );
}

/**
 * The list for the country, the fallback, or a short wait.
 *
 * @returns the block's body
 */
function ContactsForCountry({
  countryCode,
  isCompact,
}: {
  countryCode: string | null;
  isCompact: boolean;
}) {
  const { t } = useTranslation('safety');
  const { contacts, isLoading, hasNone, loadFailed } = useSafetyContacts(countryCode);
  if (isLoading) return <p className="m-0 type-body text-ink-muted">{t('block.loading')}</p>;
  if (countryCode !== null && contacts.length > 0) {
    return (
      <CountryContactList contacts={contacts} countryCode={countryCode} isCompact={isCompact} />
    );
  }
  // No row for this country (or no country, or the read failed): the fallback.
  return (
    <div className="flex flex-col gap-1">
      <LocalEmergencyLine />
      <p className="m-0 type-body text-ink-muted">
        {hasNone || loadFailed ? t('block.fallbackNoRow') : t('block.fallbackUnknown')}
      </p>
      <InternationalDirectories />
    </div>
  );
}

/** The country code that holds the international fallback rows (ISO 3166's "unknown"). */
const internationalCountryCode = 'ZZ';

/**
 * The two international directories, for a country with no contacts of its own: where to find a
 * children's helpline and where to report child sexual abuse material (decided 23 Oct 2026, Q9c).
 *
 * @returns the list, or nothing while it loads or when the rows are missing
 */
function InternationalDirectories() {
  const { t, i18n } = useTranslation('safety');
  const { contacts } = useSafetyContacts(internationalCountryCode);
  const firstContact = contacts[0];
  if (firstContact === undefined) return null;
  // The check date comes from the rows themselves, so it stays right when they are re-checked.
  const checkedOn = new Intl.DateTimeFormat(dateLocaleFor(i18n.language), {
    dateStyle: 'long',
  }).format(new Date(`${firstContact.lastCheckedOn}T12:00:00`));
  return (
    <>
      <p className="m-0 mt-3 type-body text-ink-muted">
        {t('block.international', { date: checkedOn })}
      </p>
      <ul className="m-0 list-none p-0">
        {contacts.map((contact) => (
          <SafetyContactRow key={contact.id} contact={contact} />
        ))}
      </ul>
    </>
  );
}

/** The two looks of the block's box. */
const fullBoxClasses =
  'flex flex-col gap-4 rounded-card border border-(--warning-border) bg-(--warning-bg) p-4';
const compactClasses = 'flex flex-col gap-2';

/** What the section needs. */
interface SafetyContactsSectionProps {
  /** The country to show, or null when it isn't known. */
  countryCode: string | null;
  /** False while the visitor's country is still being looked up. */
  isCountryKnown?: boolean;
  /** True for the one-line rows straight on the page (board J11). */
  isCompact: boolean;
  /** The country list, when it belongs inside the box. */
  children?: ReactNode;
}

/**
 * Renders the section.
 *
 * @param props - see SafetyContactsSectionProps
 * @returns the heading, the country's contacts and what the caller puts under them
 */
export function SafetyContactsSection({
  countryCode,
  isCountryKnown = true,
  isCompact,
  children,
}: SafetyContactsSectionProps) {
  const { t } = useTranslation('safety');
  return (
    <section
      aria-labelledby="safety-contacts-heading"
      className={isCompact ? compactClasses : fullBoxClasses}
    >
      <h2
        id="safety-contacts-heading"
        className="m-0 font-heading type-subheading font-bold text-ink-heading"
      >
        {t('block.heading')}
      </h2>
      <p className="m-0 type-body text-ink-muted">{t('block.intro')}</p>
      {isCountryKnown ? (
        <ContactsForCountry countryCode={countryCode} isCompact={isCompact} />
      ) : null}
      {children}
    </section>
  );
}
