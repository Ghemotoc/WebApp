/**
 * SafetyContactNotes: the two phone lines for the visitor's country as notes pinned under the
 * public report form's title (NEWLOOK-12b, board J11, kit `.hjnotes .hjbub` with `.hjnum`):
 * the emergency number in a white note, the children's helpline in a yellow one set a little
 * lower, each the number in big type and "Emergency, Romania" under it, then the hours.
 *
 * The numbers come only from the database (S1-E10-13a: never hard-coded), for the account's
 * country or the connection's (useVisitorCountry); "Wrong country?" under the notes offers every
 * covered country, Romania first (Q9b). Every contact shows its hours (S1-E10-13a), so a note
 * carries them in the small meta size, which the board leaves out (docs/board-fixes.md, J11).
 * A country with a helpline but no emergency number starts with "Call the local emergency number."
 * A country with no phone line, or none known, falls back to the compact SafetyContactsSection for
 * the same country, which says that line too. There is one country list, always under the contacts,
 * and it keeps the choice (S1-E10-24).
 * Who shows it: NoticePage (the band's left column). What it calls: useVisitorCountry,
 * useSafetyContacts, PhoneNumber from SafetyContactRow, openingHoursFor, CountryPicker.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import type { SafetyContact } from '../api/safetyContacts';
import { useSafetyContacts } from '../hooks/useSafetyContacts';
import { useVisitorCountry } from '../hooks/useVisitorCountry';
import { countryName } from '../lib/countries';
import { hasEmergencyNumber } from '../lib/emergencyNumber';
import { openingHoursFor } from '../lib/openingHours';
import { registerSafetyTranslations } from '../registerSafetyTranslations';

import { CountryPicker } from './CountryPicker';
import { LocalEmergencyLine } from './LocalEmergencyLine';
import { PhoneNumber } from './SafetyContactRow';
import { SafetyContactsSection } from './SafetyContactsSection';

/** The kinds the board draws as notes, in order: the emergency number, then the children's
 * helpline. A country lists several lines of a kind (999, its text service, 101), so each note
 * takes the first one with a number. */
const noteKinds = ['emergency', 'child_helpline'] as const;

/** A contact that has a phone number. */
type PhoneContact = SafetyContact & { phoneNumber: string };

/**
 * Picks the note for each kind: the first line of that kind with a number.
 *
 * @param contacts - the country's contacts, in the order staff keep them
 * @returns one contact per kind that has a phone line, emergency first
 */
function pickNoteContacts(contacts: SafetyContact[]): PhoneContact[] {
  const picked: PhoneContact[] = [];
  for (const kind of noteKinds) {
    const first = contacts.find(
      (contact): contact is PhoneContact => contact.kind === kind && contact.phoneNumber !== null,
    );
    if (first !== undefined) picked.push(first);
  }
  return picked;
}

/** A note's box, as JoinNotes draws it: 232 px on a desktop, the box corner and the lift. */
const noteClasses =
  'm-0 flex w-full flex-col rounded-card px-4 py-3 type-body shadow-popover min-[600px]:w-[232px]';

/**
 * One note: the number, the kind and country, then the hours.
 *
 * @param props.contact - a contact with a phone number
 * @param props.countryCode - the country the contacts are for
 * @param props.isYellow - true for the second note, yellow and set lower
 * @returns the list item
 */
function ContactNote({
  contact,
  countryCode,
  isYellow,
}: {
  contact: PhoneContact;
  countryCode: string;
  isYellow: boolean;
}) {
  const { t, i18n } = useTranslation('safety');
  const openingHours = openingHoursFor(contact, i18n.language);
  const colour = isYellow ? 'bg-card-yellow text-on-card min-[600px]:mt-8' : 'bg-paper text-ink';
  return (
    <li className={`${noteClasses} ${colour}`}>
      {/* The number in the big heading type (the kit's Funnel Display is the wordmark's only). */}
      <PhoneNumber
        phoneNumber={contact.phoneNumber}
        label={contact.label}
        classes="block font-heading type-title"
      />
      <span>
        {t('notes.line', {
          kind: t(`kinds.${contact.kind}`),
          country: countryName(countryCode, i18n.language),
        })}
      </span>
      {openingHours !== null && <span className="type-meta">{openingHours}</span>}
    </li>
  );
}

/**
 * The notes for a country, or the compact section when it has no phone line.
 *
 * @param props.countryCode - the visitor's or the chosen country, or null when unknown
 * @returns the list of notes, a wait, or the compact section
 */
function NotesForCountry({ countryCode }: { countryCode: string | null }) {
  const { t } = useTranslation('safety');
  const { contacts, isLoading } = useSafetyContacts(countryCode);
  if (isLoading) return <p className="m-0 type-body text-ink-muted">{t('block.loading')}</p>;
  // Step 1: one note per kind, from lines with a number; online lines stay in the full block.
  const phoneLines = pickNoteContacts(contacts);
  // Step 2: a country with neither line (or no country) gets the compact section.
  if (countryCode === null || phoneLines.length === 0)
    return <SafetyContactsSection countryCode={countryCode} isCompact />;
  // Step 3: the notes, the emergency number first, or the line that says to call it.
  return (
    <>
      {!hasEmergencyNumber(contacts) && <LocalEmergencyLine />}
      <ul
        aria-label={t('block.heading')}
        className="m-0 flex list-none flex-wrap items-start gap-4 p-0"
      >
        {phoneLines.map((contact, index) => (
          <ContactNote
            key={contact.id}
            contact={contact}
            countryCode={countryCode}
            isYellow={index > 0}
          />
        ))}
      </ul>
    </>
  );
}

/**
 * Renders the notes and the country picker.
 *
 * @returns the notes with "Wrong country?" under them, or nothing until the country is known
 */
export function SafetyContactNotes() {
  const { i18n } = useTranslation();
  registerSafetyTranslations(i18n);
  const visitor = useVisitorCountry();
  const [chosenCountry, setChosenCountry] = useState<string | null>(null);
  if (!visitor.isKnown) return null;
  return (
    <div className="flex flex-col gap-6">
      <NotesForCountry countryCode={chosenCountry ?? visitor.countryCode} />
      <div className="w-fit">
        <CountryPicker chosen={chosenCountry} onChoose={setChosenCountry} />
      </div>
    </div>
  );
}
