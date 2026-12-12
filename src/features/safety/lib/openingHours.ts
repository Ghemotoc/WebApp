/**
 * openingHours: a safety contact's opening hours in the page's language (story S1-E10-13a; the
 * Romanian hours staff write since S1-E10-13b).
 *
 * Who calls it: SafetyContactRow (both rows) and SafetyContactNotes (the report page's notes,
 * NEWLOOK-12b). What it calls: nothing.
 */
import type { SafetyContact } from '../api/safetyContacts';

/**
 * Picks the opening hours in the page's language.
 *
 * @param contact - the contact
 * @param language - the page's language
 * @returns the Romanian hours on a Romanian page when staff wrote them (S1-E10-13b), else the
 *   English ones, or null when the contact has none
 */
export function openingHoursFor(contact: SafetyContact, language: string): string | null {
  if (language.startsWith('ro') && contact.openingHoursRo !== null) return contact.openingHoursRo;
  return contact.openingHours;
}
