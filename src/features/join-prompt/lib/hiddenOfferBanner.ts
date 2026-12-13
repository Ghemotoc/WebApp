/**
 * hiddenOfferBanner: remembers on this device that a visitor hid the offer banner with its ×
 * (bundle PLANS-1, board A10c: the strip has a "Hide this notice" button).
 *
 * What it keeps: only the words of the line that was hidden, in localStorage, so a new line from
 * staff shows again. No account, no address and nothing about the visitor (CLAUDE.md rule 7: no
 * tracking); it is a setting of the page, like the theme.
 * Who calls it: components/OfferBanner.tsx.
 */

/** The localStorage key. */
export const HIDDEN_OFFER_BANNER_KEY = 'offer-banner-hidden';

/**
 * Reads the words of the line the visitor hid on this device.
 *
 * @returns the words, or null when nothing was hidden or storage is blocked (a private window)
 */
export function readHiddenOfferBanner(): string | null {
  try {
    return window.localStorage.getItem(HIDDEN_OFFER_BANNER_KEY);
  } catch {
    return null;
  }
}

/**
 * Remembers that the visitor hid this line.
 *
 * @param words - the line that was hidden
 * @returns true when it was saved; false when storage is blocked (the banner then stays hidden
 *   only until the page reloads)
 */
export function saveHiddenOfferBanner(words: string): boolean {
  try {
    window.localStorage.setItem(HIDDEN_OFFER_BANNER_KEY, words);
    return true;
  } catch {
    return false;
  }
}
