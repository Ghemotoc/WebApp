/**
 * SupportContactRow: one helpline, emergency number or directory on a safeguarding case: its kind,
 * its name with the number, its hours and its official page (story S1-E10-10; split from
 * SupportContactsList in S1-E10-25).
 *
 * Who shows it: SupportContactsList. What it calls: nothing.
 */
import { useTranslation } from 'react-i18next';

import type { SupportContact } from '../api/safeguarding';

/**
 * Renders the row.
 *
 * @param props.contact - the contact
 * @returns the list item
 */
export function SupportContactRow({ contact }: { contact: SupportContact }) {
  const { t } = useTranslation('moderation');
  return (
    <li className="flex flex-col gap-1 text-ink-muted">
      <span className="type-body text-ink-muted">
        {t(`safeguarding.kinds.${contact.kind}`, { defaultValue: contact.kind })}
      </span>
      <span className="font-semibold text-ink">
        {contact.label}
        {contact.phoneNumber !== null && (
          <>
            {' · '}
            <a
              href={`tel:${contact.phoneNumber.replace(/\s+/g, '')}`}
              className="text-link underline"
            >
              {contact.phoneNumber}
            </a>
          </>
        )}
      </span>
      {contact.openingHours !== null && (
        <span className="type-body text-ink-muted">{contact.openingHours}</span>
      )}
      {contact.link !== null && (
        <a
          href={contact.link}
          target="_blank"
          rel="noopener noreferrer"
          className="w-fit type-body text-link underline"
        >
          {contact.link}
        </a>
      )}
    </li>
  );
}
