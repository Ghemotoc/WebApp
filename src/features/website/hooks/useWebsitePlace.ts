/**
 * useWebsitePlace: the language of the website page on screen, and links that keep it (LANG-1:
 * "/ro/help" is Romanian, the plain "/help" English; replacing LOCALISE-1's "/se/sv/help").
 *
 * Who calls it: useWebsiteContent (which page text to read), the website's own links (the help
 * centre, a help page's crumbs, the home page bands, CMS text) and the notice strip.
 * What it calls: the router's current address and src/lib/websitePlace.ts.
 */
import { useLocation } from 'react-router';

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
 * Gives a function that turns a website page's path into a link from the page on screen.
 *
 * @returns linkTo("/help/reporting") is "/ro/help/reporting" on a page at /ro, so a reader stays
 *   in their language. On an English page, an app page, and for any path that isn't a website
 *   page, the path comes back unchanged.
 */
export function useWebsiteLink(): (path: string) => string {
  const place = useWebsitePlace();
  return (path) => (place !== null && isWebsitePagePath(path) ? pathAtPlace(place, path) : path);
}
