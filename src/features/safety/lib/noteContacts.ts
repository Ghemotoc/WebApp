/**
 * Picks the contacts that the notes on the public report page show (NEWLOOK-12b, board J11; two
 * emergency numbers since S1-E10-39).
 *
 * Who calls it: SafetyContactNotes. The numbers themselves come only from the database (S1-E10-13a).
 */
import type { SafetyContact } from '../api/safetyContacts';

/** A contact that has a phone number. */
export type PhoneContact = SafetyContact & { phoneNumber: string };

/** The kinds the board draws as notes, in order: the emergency number, then the children's
 * helpline. */
const noteKinds = ['emergency', 'child_helpline'] as const;

/**
 * Countries whose first emergency number is the police only: the position of the number that also
 * shows, the ambulance or, in South Africa, the number for every service from a mobile phone
 * (Nora, SAFETY, 24 Dec 2026, 17:29 UTC; S1-E10-39). Other countries keep one number, because their
 * further rows are text services or numbers that are not urgent.
 */
const secondEmergencyPosition: Partial<Record<string, number>> = { BR: 2, NO: 2, SG: 3, ZA: 2 };

/**
 * Picks the contacts for each note. A country lists several lines of a kind (999, its text service,
 * 101), so a note takes the first one with a number, and the emergency note of the countries above
 * takes a second.
 *
 * @param countryCode - the country the contacts are for
 * @param contacts - the country's contacts, in the order staff keep them
 * @returns one list per note, the emergency note first; a kind with no phone line has no note
 */
export function pickNoteContacts(countryCode: string, contacts: SafetyContact[]): PhoneContact[][] {
  const phoneLines = contacts.filter(
    (contact): contact is PhoneContact => contact.phoneNumber !== null,
  );
  const notes: PhoneContact[][] = [];
  for (const kind of noteKinds) {
    // Step 1: the first line of this kind.
    const [first, ...others] = phoneLines.filter((contact) => contact.kind === kind);
    if (first === undefined) continue;
    // Step 2: the second emergency number, in the countries that need one.
    const second = others.find(
      (contact) =>
        kind === 'emergency' && contact.position === secondEmergencyPosition[countryCode],
    );
    notes.push(second === undefined ? [first] : [first, second]);
  }
  return notes;
}
