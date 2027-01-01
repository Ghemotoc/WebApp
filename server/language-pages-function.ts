/**
 * What answers every address that starts with a language, such as "/ro/discover" or "/sv/help".
 *
 * - The app pages (LANG-2; Robert, 17 Dec 2026): "/ro/discover", a named list
 *   ("/ro/discover/all/classics", S1-E5-35), a category, genre, mood
 *   (MOODS-3) or tag list ("/ro/discover/g/romance"), a saved search ("/ro/discover/poetry/sad", SAVED-1),
 *   "/ro/forums", "/ro/prompts" (S1-E11-107), a classic writer's page ("/ro/authors/ion-creanga", S1-E5-17),
 *   "/ro/contact" and a legal page ("/ro/legal/terms", S1-E14-10) go to the same
 *   functions as their English pages at the plain address; those read the language from the address
 *   and lead a closed language to the plain page (S1-E18-02, which gave every language these pages).
 * - Everything else: the website pages in that language, such as "/ro/help" (LANG-1), and the older
 *   "/ro/<language>/…" addresses, which forward for good (server/localised-page-function.ts).
 *
 * Who calls it: functions/<language>/[[path]].ts, one file a language, because Cloudflare runs a
 * function only for the addresses its file name matches. What it calls: the functions of the plain
 * addresses and server/localised-page-function.ts.
 */
import { onRequestGet as authorPage } from '../functions/authors/[slug]';
import { onRequestGet as namesPage } from '../functions/character-names/[[path]]';
import { onRequestGet as contactPage } from '../functions/contact';
import { onRequestGet as shelfListPage } from '../functions/discover/all/[list]';
import { onRequestGet as categoryPage } from '../functions/discover/c/[slug]';
import { onRequestGet as genrePage } from '../functions/discover/g/[genre]';
import { onRequestGet as discoverPage } from '../functions/discover/index';
import { onRequestGet as savedSearchPairPage } from '../functions/discover/[first]/[second]';
import { onRequestGet as savedSearchTriplePage } from '../functions/discover/[first]/[second]/[third]';
import { onRequestGet as moodPage } from '../functions/discover/m/[mood]';
import { onRequestGet as tagPage } from '../functions/discover/t/[tag]';
import { onRequestGet as forumsPage } from '../functions/forums/[[path]]';
import { onRequestGet as legalPage } from '../functions/legal/[document]';
import { onRequestGet as promptsPage } from '../functions/prompts/[[path]]';
import { pathWithoutPlace } from '../src/lib/websitePlace';
import { onRequestGet as websitePage } from './localised-page-function';

/** What every function here needs from Cloudflare: the request and the site's settings. */
type LanguagePagesContext = Parameters<typeof websitePage>[0];

/** One kind of app page: the address it matches and the function that answers it. */
interface LanguageAppPage {
  pattern: RegExp;
  answer: (context: LanguagePagesContext) => Promise<Response>;
}

/** The app pages, matched on the path after the language. */
const languageAppPages: LanguageAppPage[] = [
  { pattern: /^\/discover\/?$/, answer: discoverPage },
  { pattern: /^\/discover\/all\/[^/]+\/?$/, answer: shelfListPage },
  { pattern: /^\/discover\/c\/[^/]+\/?$/, answer: categoryPage },
  { pattern: /^\/discover\/g\/[^/]+\/?$/, answer: genrePage },
  { pattern: /^\/discover\/m\/[^/]+\/?$/, answer: moodPage },
  { pattern: /^\/discover\/t\/[^/]+\/?$/, answer: tagPage },
  // SAVED-1: a saved search such as /ro/discover/poetry/sad (after the
  // c/g/m/t pages above, which win because find() takes the first match).
  { pattern: /^\/discover\/[^/]+\/[^/]+\/?$/, answer: savedSearchPairPage },
  { pattern: /^\/discover\/[^/]+\/[^/]+\/[^/]+\/?$/, answer: savedSearchTriplePage },
  { pattern: /^\/forums\/?$/, answer: forumsPage },
  // The library of writing prompts, at every address under it (S1-E11-129).
  { pattern: /^\/prompts(?:\/|$)/, answer: promptsPage },
  { pattern: /^\/authors\/[^/]+\/?$/, answer: authorPage },
  // The names for characters, at every address under them (S1-E3-28).
  { pattern: /^\/character-(?:last-)?names(?:\/|$)/, answer: namesPage },
  { pattern: /^\/contact\/?$/, answer: contactPage },
  { pattern: /^\/legal\/[^/]+\/?$/, answer: legalPage },
];

/**
 * Answers GET /<language>/….
 *
 * @param context - Cloudflare's request context
 * @returns the app page with its own search words in that language, or the website page's answer
 */
export const onRequestGet = async (context: LanguagePagesContext): Promise<Response> => {
  // Step 1: the path after the language ("/ro/discover" → "/discover").
  const path = pathWithoutPlace(new URL(context.request.url).pathname);
  // Step 2: an app page goes to the function that builds its English page too.
  const appPage = languageAppPages.find((page) => page.pattern.test(path));
  if (appPage !== undefined) return appPage.answer(context);
  // Step 3: anything else is a website page (or an older address that forwards).
  return websitePage(context);
};
