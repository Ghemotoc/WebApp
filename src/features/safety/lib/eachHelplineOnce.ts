/**
 * Leaves a helpline out of the list when its number already stands there (S1-E10-46; Nora, SAFETY,
 * 2 Jan 2027).
 *
 * In some countries the children's helpline is also the crisis line for young people. One line is
 * enough, so a person who needs help finds the right one faster. safety_contacts_for() does the same
 * for the apps.
 * Who calls it: api/safetyContacts.ts. What it calls: telephoneHref, which ignores spaces and dashes.
 */
import type { SafetyContact } from '../api/safetyContacts';

import { telephoneHref } from './phoneLink';

/**
 * Takes out each youth crisis line that has the number of a children's helpline.
 *
 * @param contacts - the contacts of one country
 * @returns the others, in the same order. Two emergency lines with one number both stay, because the
 *   second one is for texting, and a line with only a link stays too
 */
export function withEachHelplineOnce(contacts: SafetyContact[]): SafetyContact[] {
  const helplines = new Set(
    contacts
      .filter((contact) => contact.kind === 'child_helpline' && contact.phoneNumber !== null)
      .map((contact) => telephoneHref(contact.phoneNumber ?? '')),
  );
  return contacts.filter(
    ({ kind, phoneNumber }) =>
      kind !== 'crisis_youth' || phoneNumber === null || !helplines.has(telephoneHref(phoneNumber)),
  );
}
