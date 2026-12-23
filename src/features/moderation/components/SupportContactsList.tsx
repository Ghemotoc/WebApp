/**
 * SupportContactsList: the helplines and emergency numbers for the person in a safeguarding case,
 * for their country (story S1-E10-10; criterion 1; contacts seeded from research G4 in S1-E10-13a).
 * A country without contacts, or an account without a country, shows the two international
 * directories with a line saying so, never another country's numbers (S1-E10-25). When no
 * emergency number is in the list, "Find the local emergency number" stands first.
 *
 * Who shows it: SafeguardingPanel. What it reads: the SupportContacts it is given.
 */
import { useTranslation } from 'react-i18next';

import type { SupportContacts } from '../api/safeguarding';

import { SupportContactRow } from './SupportContactRow';

/**
 * Renders the list.
 *
 * @param props.contacts - the contacts and whose country they are for
 * @returns the list
 */
export function SupportContactsList({ contacts }: { contacts: SupportContacts }) {
  const { t } = useTranslation('moderation');
  const hasEmergencyNumber = contacts.contacts.some(
    (contact) => contact.kind === 'emergency' && contact.phoneNumber !== null,
  );
  return (
    <div className="flex flex-col gap-3">
      <h3 className="m-0 type-body font-bold text-ink-heading">
        {contacts.countryCode === null
          ? t('safeguarding.contactsHeadingUnknown')
          : t('safeguarding.contactsHeading', { country: contacts.countryCode })}
      </h3>
      {!hasEmergencyNumber && (
        <p className="m-0 type-body font-semibold text-ink">
          {t('safeguarding.contactsEmergency')}
        </p>
      )}
      {contacts.isFallback && (
        <p className="m-0 type-body text-ink-muted">
          {contacts.countryCode === null
            ? t('safeguarding.contactsUnknownCountry')
            : t('safeguarding.contactsFallback')}
        </p>
      )}
      {contacts.contacts.length === 0 && (
        <p className="m-0 text-ink-muted">{t('safeguarding.noContacts')}</p>
      )}
      <ul className="m-0 flex list-none flex-col gap-2 p-0">
        {contacts.contacts.map((contact) => (
          <SupportContactRow key={`${contact.kind}-${contact.label}`} contact={contact} />
        ))}
      </ul>
    </div>
  );
}
