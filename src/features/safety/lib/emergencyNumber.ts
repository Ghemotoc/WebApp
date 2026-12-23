/**
 * Whether a country's contacts hold an emergency number (story S1-E10-24).
 *
 * Who calls it: SafetyContactsSection and SafetyContactNotes. When there is none, they say "Call the
 * local emergency number." first (Nora, SAFETY, night check of 23 Dec 2026).
 */
import type { SafetyContact } from '../api/safetyContacts';

/**
 * Looks for an emergency line that can be called.
 *
 * @param contacts - one country's contacts
 * @returns true when one of them is an emergency line with a phone number
 */
export function hasEmergencyNumber(contacts: SafetyContact[]): boolean {
  return contacts.some((contact) => contact.kind === 'emergency' && contact.phoneNumber !== null);
}
