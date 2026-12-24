/**
 * Which languages have pages at an address of their own: English and Romanian always, and every
 * language staff open (story S1-E18-02; Robert, 24 Dec 2026: the languages go out as soon as they are
 * ready).
 *
 * Why the server asks: "/sv/discover" is a page for search engines only once Swedish is open. Until
 * then the address leads to the plain one, no page names it as its Swedish version, and the sitemap
 * leaves it out.
 * Why the answer is kept for ten minutes: every Discover, forums, contact, list and legal page needs
 * it, and it changes a few times a year. So a language appears in search at most ten minutes after
 * staff open it. When the database doesn't answer, the last known list stands.
 * Who calls it: the Pages Functions of those pages and the sitemap's; the local server
 * (server/pages-functions-plugin.ts) reads it fresh each time, so a test can open a language.
 * What it calls: website_places() through fetchWebsiteMarkets() in server/website-head.ts.
 */
import { appPageLanguages, type AppPageLanguage } from '../src/lib/appPageLanguages.ts';
import { listedLanguagesOf } from '../src/lib/websitePlace.ts';
import type { DatabaseSettings } from './link-preview.ts';
import { fetchWebsiteMarkets } from './website-head.ts';

/** The languages every page has, whatever the database says (LANG-2). */
export const alwaysOpenLanguages: readonly AppPageLanguage[] = ['en', 'ro'];

/** How long one answer is used, in milliseconds. */
const KEPT_FOR_MILLISECONDS = 10 * 60 * 1000;

/** How long a page waits for the list; it has a time of its own so a slow list never holds a page. */
const READ_LIMIT_MILLISECONDS = 1500;

/** One answer and when it was read. */
interface KeptAnswer {
  languages: readonly AppPageLanguage[];
  readAt: number;
}

/** The last answer from each database. Only finished answers are kept, never a read under way. */
const keptAnswers = new Map<string, KeptAnswer>();

/**
 * Asks the database which languages are open.
 *
 * @param settings - the Supabase address and public anon key
 * @returns English, Romanian and every open language, in the menus' order
 * Errors: throws when the database answers with an error or doesn't answer in time.
 */
export async function fetchOpenLanguages(
  settings: Pick<DatabaseSettings, 'supabaseUrl' | 'anonKey'>,
): Promise<readonly AppPageLanguage[]> {
  const listed = listedLanguagesOf(
    await fetchWebsiteMarkets({
      supabaseUrl: settings.supabaseUrl,
      anonKey: settings.anonKey,
      giveUp: AbortSignal.timeout(READ_LIMIT_MILLISECONDS),
    }),
  );
  return appPageLanguages.filter(
    (language) => alwaysOpenLanguages.includes(language) || listed.includes(language),
  );
}

/**
 * The open languages, from memory when they were read in the last ten minutes.
 *
 * @param settings - the Supabase address and public anon key
 * @param now - the current time, for the tests
 * @returns the languages; the last known ones, or English and Romanian, when the database can't be
 *   reached
 * Errors: none.
 */
export async function openLanguagesOf(
  settings: Pick<DatabaseSettings, 'supabaseUrl' | 'anonKey'>,
  now: number = Date.now(),
): Promise<readonly AppPageLanguage[]> {
  // Step 1: a recent answer is used as it is.
  const kept = keptAnswers.get(settings.supabaseUrl);
  if (kept !== undefined && now - kept.readAt < KEPT_FOR_MILLISECONDS) return kept.languages;
  // Step 2: a new answer, kept for the pages after this one.
  try {
    const languages = await fetchOpenLanguages(settings);
    keptAnswers.set(settings.supabaseUrl, { languages, readAt: now });
    return languages;
  } catch {
    // Step 3: no answer: what was known before. It isn't kept as new, so the next page asks again.
    console.warn('Open languages: the database could not be reached; the last known list stands.');
    return kept?.languages ?? alwaysOpenLanguages;
  }
}
