/**
 * The language of a visit that opened on an address naming one, such as "/sv", "/sv/help" or
 * "/class?open-in=sv"
 * (S1-E18-25; Robert, 24 Dec 2026: the link for Svenska opened the English page).
 *
 * The rule: such a link shows what it promises. Its language wins over the one kept in this browser
 * and over the account's, until the page is closed or the person picks a language from the menu.
 * It is kept in memory only, never saved: a link is not a choice, so a later visit to a plain
 * address opens in the person's own language again (LANG-3).
 * Who calls it: src/main.tsx (startVisitLanguage), useInterfaceLanguage (endVisitLanguage, when the
 * person picks a language) and src/features/language/lib/settleVisitLanguage.ts (reads it).
 * What it calls: src/lib/language-preference.ts.
 */
import type { SupportedLanguage } from './i18n';
import { languageNamedBy } from './language-preference';

/** The visit's language, or null when the address named none (or it no longer counts). */
let visitLanguage: SupportedLanguage | null = null;

/**
 * Notes the visit's language as the app starts.
 *
 * @param address - the address the visit opened on, with its query
 * @param startingLanguage - the language the app starts in; another one than the address's means
 *   that one is closed or its text didn't load, so the visit has no language of its own
 */
export function startVisitLanguage(address: string, startingLanguage: SupportedLanguage): void {
  visitLanguage = languageNamedBy(address) === startingLanguage ? startingLanguage : null;
}

/**
 * The visit's language.
 *
 * @returns the language, or null when the person's own language counts
 */
export function currentVisitLanguage(): SupportedLanguage | null {
  return visitLanguage;
}

/** Forgets the visit's language: the person picked one, or the address's is closed. */
export function endVisitLanguage(): void {
  visitLanguage = null;
}
