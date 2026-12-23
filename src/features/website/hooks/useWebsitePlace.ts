/**
 * useWebsitePlace: the language of the website page on screen, and links that keep it (LANG-1:
 * "/ro/help" is Romanian, the plain "/help" English; replacing LOCALISE-1's "/se/sv/help").
 *
 * Who calls it: useWebsiteContent (which page text to read), the website's own links (the help
 * centre, a help page's crumbs, the home page bands, CMS text), the landing pages' buttons, the
 * footer (S1-E11-86) and the notice strip.
 * What it calls: the router's current address, src/lib/websitePlace.ts and
 * src/lib/appPageLanguages.ts.
 */
import { useLocation } from 'react-router';

import { isAppPageLanguage, isAppPagePath } from '@/lib/appPageLanguages';
import {
  fallbackPlace,
  isWebsitePagePath,
  pathAtPlace,
  pathWithoutPlace,
  placeOfPath,
  type WebsitePlace,
} from '@/lib/websitePlace';

/**
 * Reads the language from the address on screen.
 *
 * @returns the place ({ country: "", language: "ro" }); English for a website page at its plain
 *   address ("/help"); null on an app page (Discover, a story, Settings)
 */
export function useWebsitePlace(): WebsitePlace | null {
  const { pathname } = useLocation();
  // Step 1: a language in front of the address names the page's language.
  const place = placeOfPath(pathname);
  if (place !== null) return place;
  // Step 2: a website page with none is the English page; an app page has no place.
  return isWebsitePagePath(pathWithoutPlace(pathname)) ? fallbackPlace : null;
}

/**
 * Says whether a page has a copy at an address in this language: every website page does, and the
 * app pages (Discover and its lists, the forums list, Contact us) do in the languages they are
 * written in (LANG-2).
 *
 * @param path - the page's own path, such as "/contact"; may end in "?…" or "#…"
 * @param language - the language of the page on screen
 * @returns true when the link can keep the language
 */
function hasCopyInLanguage(path: string, language: string): boolean {
  if (isWebsitePagePath(path)) return true;
  const pathOnly = path.split(/[?#]/)[0] ?? path;
  return isAppPageLanguage(language) && isAppPagePath(pathOnly);
}

/**
 * Gives a function that turns a page's path into a link from the page on screen.
 *
 * @returns linkTo("/help/reporting") is "/ro/help/reporting" on a page at /ro, and "/contact" is
 *   "/ro/contact", so a reader stays in their language (S1-E11-86: the Contact links on the
 *   Romanian About page opened the English form). At a plain address, and for any path without a
 *   copy in that language, the path comes back unchanged.
 */
export function useWebsiteLink(): (path: string) => string {
  const place = useWebsitePlace();
  return (path) =>
    place !== null && hasCopyInLanguage(path, place.language) ? pathAtPlace(place, path) : path;
}
