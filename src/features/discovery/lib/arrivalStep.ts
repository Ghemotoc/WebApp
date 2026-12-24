/**
 * The arrival step of an app page (LANG-2, LANG-3): whether a signed-out visitor with no language
 * of their own takes the address's language, moves to their own language's address, or stays.
 *
 * Who calls it: components/AppPageLanguageLayout.tsx, on the page the visit started on.
 * What it calls: src/lib/appPageLanguages.ts and src/lib/websitePlace.ts.
 */
import { isAppPageLanguage, type AppPageLanguage } from '@/lib/appPageLanguages';
import { plainAddressLanguage } from '@/lib/websitePlace';

/** What to do on arrival: give the interface a language, move the address, or nothing. */
export type ArrivalStep =
  | { kind: 'adopt'; language: AppPageLanguage }
  | { kind: 'move'; language: AppPageLanguage }
  | { kind: 'stay' };

/**
 * Decides the arrival step for a visitor with no language of their own.
 *
 * @param addressLanguage - the address's language ("en" for a plain address)
 * @param interfaceLanguage - the interface language now
 * @param openLanguages - the languages the language menu offers
 * @returns adopt: an address naming an open app page language gives it to the interface; move:
 *   at a plain address, an interface in another open language moves the address to it;
 *   otherwise stay
 */
export function arrivalStep(
  addressLanguage: string,
  interfaceLanguage: string,
  openLanguages: readonly string[],
): ArrivalStep {
  // Step 1: already in step.
  if (addressLanguage === interfaceLanguage) return { kind: 'stay' };
  // Step 2: an address that names its language gives it to the interface, when open.
  if (addressLanguage !== plainAddressLanguage) {
    const canAdopt = isAppPageLanguage(addressLanguage) && openLanguages.includes(addressLanguage);
    return canAdopt ? { kind: 'adopt', language: addressLanguage } : { kind: 'stay' };
  }
  // Step 3: a plain address moves to the interface's language when that is open too. The server
  // leads a closed language's address back to the plain one (S1-E18-02), so it must not move there.
  return isAppPageLanguage(interfaceLanguage) && openLanguages.includes(interfaceLanguage)
    ? { kind: 'move', language: interfaceLanguage }
    : { kind: 'stay' };
}
