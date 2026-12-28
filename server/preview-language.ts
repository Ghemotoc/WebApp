/**
 * The language a shared link's preview is worded in (story S1-E18-35; Robert, 24 Dec 2026: "The link
 * previews also need to be localised and translated").
 *
 * Why the link says it: WhatsApp, Messenger and the others fetch a preview once for everybody in the
 * chat and don't say which language the reader uses. So the share buttons add the sharer's own
 * language to the link ("?lang=sv", src/lib/linkLanguage.ts) and the preview follows it.
 * The rule, first one that is open wins:
 *   1. the language the link asks for ("?lang=sv");
 *   2. the language of what is shared (a French story's preview is in French);
 *   3. English.
 * Only the site's own words follow it. A title, a blurb or a post stays as its writer wrote it. The
 * page behind the link still opens in the reader's own language, nothing is saved, and the page's
 * canonical address stays the plain one (Oscar, BUILD ORDER, 24 Dec 2026). Only the shared address
 * (og:url) keeps the language, because Facebook reads the preview from there (Leo, SEO, 24 Dec 2026).
 * Who calls it: link-preview.ts, profile-head.ts, space-head.ts, forum-head.ts, join-head.ts, series-head.ts,
 * search-page-head.ts and app-page-head.ts (classics and the list of spaces), and
 * functions/sign-up.ts and sign-in.ts for staff's own search words. What it calls: page-texts.ts for
 * the languages that have words here, and the host's list of open languages (open-languages.ts).
 */
import { LINK_LANGUAGE_PARAMETER } from '../src/lib/linkLanguage.ts';
import {
  isAppPageLanguage,
  openLanguagesFrom,
  type AppPageLanguage,
  type OpenLanguagesHost,
} from './app-page-language.ts';
import { hasPageTexts } from './page-texts.ts';

/** The two languages that are always open, so nobody has to ask the database about them. */
const alwaysOpenLanguages: readonly AppPageLanguage[] = ['en', 'ro'];

/** Norwegian without a written form, and Nynorsk: both read the site in Bokmål. */
const norwegianCodes: readonly string[] = ['no', 'nn'];

/**
 * The language of a story's own words on this site, open or not.
 *
 * @param contentLanguage - the language of what is shared ("sv", "ru"), or null when it has none
 * @returns that language when the site has words in it, English otherwise
 */
export function ownPreviewLanguage(contentLanguage: string | null): AppPageLanguage {
  if (contentLanguage === null || !/^[a-z]{2,3}(-[A-Z]{2})?$/.test(contentLanguage)) return 'en';
  // A story may carry a three-letter or a country code: "ron" is "ro" and "pt-BR" is "pt".
  const shortCode = new Intl.Locale(contentLanguage).language;
  const language = norwegianCodes.includes(shortCode) ? 'nb' : shortCode;
  return hasPageTexts(language) && isAppPageLanguage(language) ? language : 'en';
}

/**
 * The language a link asks for.
 *
 * @param url - the request's address ("https://…/s/my-story?lang=sv")
 * @returns the language, open or not; null when the link asks for none, or for one the site hasn't
 */
export function askedPreviewLanguage(url: URL): AppPageLanguage | null {
  const asked = url.searchParams.get(LINK_LANGUAGE_PARAMETER);
  return asked !== null && isAppPageLanguage(asked) && hasPageTexts(asked) ? asked : null;
}

/**
 * Picks the preview's language by the rule in the file header.
 *
 * @param url - the request's address
 * @param host - the handler's host, which knows the open languages
 * @param contentLanguage - the language of what is shared, or null when it has none (a profile)
 * @returns the language
 * Errors: none; when the open languages can't be read, English and Romanian count as open.
 */
export async function previewLanguageFor(
  url: URL,
  host: OpenLanguagesHost,
  contentLanguage: string | null,
): Promise<AppPageLanguage> {
  const wishes = [askedPreviewLanguage(url), ownPreviewLanguage(contentLanguage)];
  for (const wish of wishes) {
    if (wish === null) continue;
    if (alwaysOpenLanguages.includes(wish)) return wish;
    if ((await openOrAlwaysOpen(host)).includes(wish)) return wish;
  }
  return 'en';
}

/**
 * Keeps the link's language in the shared address (og:url). Facebook and Messenger take the preview
 * from the address og:url names, so a plain one there would bring the plain page's words back.
 * Search engines read the canonical link, which stays plain.
 *
 * @param tags - the page's head tags as one HTML text, with og:url at the plain address
 * @param url - the request's address
 * @param language - the language the preview is worded in
 * @returns the tags; unchanged when the link asks for no language, or for one that isn't open
 */
export function withLanguageInSharedAddress(tags: string, url: URL, language: string): string {
  if (askedPreviewLanguage(url) !== language) return tags;
  return tags.replace(
    /(<meta property="og:url" content="[^"?]*)(">)/,
    `$1?${LINK_LANGUAGE_PARAMETER}=${language}$2`,
  );
}

/**
 * The open languages, or the two that always are when the list can't be read.
 *
 * @param host - the handler's host
 * @returns the languages
 */
async function openOrAlwaysOpen(host: OpenLanguagesHost): Promise<readonly AppPageLanguage[]> {
  try {
    return await openLanguagesFrom(host);
  } catch {
    console.warn(
      'Preview language: the open languages could not be read; English and Romanian it is.',
    );
    return alwaysOpenLanguages;
  }
}
