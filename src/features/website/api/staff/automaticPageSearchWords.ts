/**
 * The automatic search title and description a public page shows today, read from the page's own
 * first HTML, so Staff › Website › Search and sharing can open each field with them (bundle
 * SEO-META-1b; Robert, 15 Dec 2026: "But they are prefilled, yes?").
 *
 * Every public page's first HTML is written by a Pages Function (server/*-head.ts) on the same
 * site, so the staff page asks for that page like a browser would and reads its <title>, its
 * description and its <html lang>. Nothing new runs on the server and no rule is copied here, so
 * the words shown are exactly what search engines read.
 *
 * Who calls it: hooks/useAutomaticPageSearchWords.ts.
 * What it calls next: the page's own address on this site (a plain GET, no sign-in needed).
 */

import { isAppPagePath } from '@/lib/appPageLanguages';

/** A page's automatic words in one language. */
export interface AutomaticPageSearchWords {
  title: string;
  description: string;
}

/**
 * The address to ask for one page in one language.
 *
 * Help pages (LANG-1) and the app pages with a copy per language (LANG-2: Discover, its lists,
 * the forums list, Contact us) have one address per language: English at the plain address,
 * other languages with their code in front ("/ro/help", "/ro/discover"). Other pages have one
 * first HTML whatever the language.
 *
 * @param path - the page's saved address ("/help", "/discover/g/fantasy")
 * @param language - "en" or "ro"
 * @returns the address on this site to read
 */
export function automaticWordsAddress(path: string, language: string): string {
  const isHelpPage = path === '/help' || path.startsWith('/help/');
  if (language === 'en' || !(isHelpPage || isAppPagePath(path))) return path;
  return `/${language}${path}`;
}

/**
 * Puts "{{productName}}" back where the page wrote the site's name, so saved words keep following
 * the brand config if the name ever changes (CLAUDE.md: names are settings, not code).
 *
 * @param text - words read from the page
 * @param siteName - the site's name from src/config/brand.ts
 * @returns the words with the placeholder in place of the name
 */
function withNamePlaceholder(text: string, siteName: string): string {
  if (siteName === '') return text;
  return text.split(siteName).join('{{productName}}');
}

/**
 * Reads the title and description from a page's HTML, only when it is written in the language
 * asked for (a page with one address is written in one language; the other language's words
 * come only from staff).
 *
 * @param html - the page's first HTML
 * @param language - "en" or "ro"
 * @param siteName - the site's name, turned back into "{{productName}}"
 * @returns the words, or null when the page is in another language or has none
 */
export function automaticWordsFromHtml(
  html: string,
  language: string,
  siteName: string,
): AutomaticPageSearchWords | null {
  // Step 1: parse it as a document; nothing in it runs (DOMParser runs no scripts).
  const page = new DOMParser().parseFromString(html, 'text/html');
  // Step 2: the page's language ("ro", "en-GB" counts as "en").
  const pageLanguage = (page.documentElement.getAttribute('lang') ?? '').slice(0, 2).toLowerCase();
  if (pageLanguage !== language) return null;
  // Step 3: the two texts search results show.
  const title = (page.querySelector('title')?.textContent ?? '').trim();
  const description = (
    page.querySelector('meta[name="description"]')?.getAttribute('content') ?? ''
  ).trim();
  if (title === '' && description === '') return null;
  return {
    title: withNamePlaceholder(title, siteName),
    description: withNamePlaceholder(description, siteName),
  };
}

/**
 * Asks this site for a page and reads its automatic words.
 *
 * Never throws: a page that can't be read (offline, local development without the Pages
 * Functions) just leaves the fields empty, as before SEO-META-1b.
 *
 * @param path - the page's saved address
 * @param language - "en" or "ro"
 * @param siteName - the site's name from the brand config
 * @param fetcher - the fetch to use (the browser's by default; tests pass their own)
 * @returns the words, or null when there are none to show
 */
export async function fetchAutomaticPageSearchWords(
  path: string,
  language: string,
  siteName: string,
  fetcher: typeof fetch = fetch,
): Promise<AutomaticPageSearchWords | null> {
  try {
    const answer = await fetcher(automaticWordsAddress(path, language), {
      headers: { Accept: 'text/html' },
    });
    if (!answer.ok) return null;
    return automaticWordsFromHtml(await answer.text(), language, siteName);
  } catch (error) {
    // Not shown to staff: the fields simply start empty. Logged for whoever is debugging.
    console.warn('Automatic search words could not be read', path, language, error);
    return null;
  }
}
