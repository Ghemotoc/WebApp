/**
 * Cloudflare Pages Function for every address under /ro/.
 *
 * - The Romanian app pages (LANG-2; Robert, 17 Dec 2026): "/ro/discover", a category, genre, mood
 *   (MOODS-3) or tag list ("/ro/discover/g/romance"), a saved search ("/ro/discover/poetry/sad", SAVED-1),
 *   "/ro/forums", "/ro/contact" and a legal page ("/ro/legal/terms", S1-E14-10) go to the same
 *   functions as their English pages at the plain address; those read the language from the address.
 * - Everything else: the Romanian website pages, such as "/ro/help" (LANG-1), and the older
 *   "/ro/<language>/…" addresses, which forward for good (server/localised-page-function.ts,
 *   shared by every language's and country's file).
 *
 * The file's name is what makes Cloudflare run it for these addresses only.
 */
import { onRequestGet as contactPage } from '../contact';
import { onRequestGet as categoryPage } from '../discover/c/[slug]';
import { onRequestGet as genrePage } from '../discover/g/[genre]';
import { onRequestGet as discoverPage } from '../discover/index';
import { onRequestGet as savedSearchPairPage } from '../discover/[first]/[second]';
import { onRequestGet as savedSearchTriplePage } from '../discover/[first]/[second]/[third]';
import { onRequestGet as moodPage } from '../discover/m/[mood]';
import { onRequestGet as tagPage } from '../discover/t/[tag]';
import { onRequestGet as forumsPage } from '../forums/[[path]]';
import { onRequestGet as legalPage } from '../legal/[document]';
import { onRequestGet as websitePage } from '../../server/localised-page-function';

/** What every function here needs from Cloudflare: the request and the site's settings. */
type RomanianPagesContext = Parameters<typeof websitePage>[0];

/** One kind of Romanian app page: the address it matches and the function that answers it. */
interface RomanianAppPage {
  pattern: RegExp;
  answer: (context: RomanianPagesContext) => Promise<Response>;
}

/** The Romanian app pages, matched on the path after "/ro". */
const romanianAppPages: RomanianAppPage[] = [
  { pattern: /^\/discover\/?$/, answer: discoverPage },
  { pattern: /^\/discover\/c\/[^/]+\/?$/, answer: categoryPage },
  { pattern: /^\/discover\/g\/[^/]+\/?$/, answer: genrePage },
  { pattern: /^\/discover\/m\/[^/]+\/?$/, answer: moodPage },
  { pattern: /^\/discover\/t\/[^/]+\/?$/, answer: tagPage },
  // SAVED-1: a saved search such as /ro/discover/poetry/sad (after the
  // c/g/m/t pages above, which win because find() takes the first match).
  { pattern: /^\/discover\/[^/]+\/[^/]+\/?$/, answer: savedSearchPairPage },
  { pattern: /^\/discover\/[^/]+\/[^/]+\/[^/]+\/?$/, answer: savedSearchTriplePage },
  { pattern: /^\/forums\/?$/, answer: forumsPage },
  { pattern: /^\/contact\/?$/, answer: contactPage },
  { pattern: /^\/legal\/[^/]+\/?$/, answer: legalPage },
];

/**
 * Answers GET /ro/….
 *
 * @param context - Cloudflare's request context
 * @returns the Romanian app page with its own search words, or the website page's answer
 */
export const onRequestGet = async (context: RomanianPagesContext): Promise<Response> => {
  // Step 1: the path after "/ro" ("/ro/discover" → "/discover").
  const path = new URL(context.request.url).pathname.replace(/^\/ro(?=\/|$)/, '');
  // Step 2: an app page goes to the function that builds its English page too.
  const appPage = romanianAppPages.find((page) => page.pattern.test(path));
  if (appPage !== undefined) return appPage.answer(context);
  // Step 3: anything else is a website page (or an older address that forwards).
  return websitePage(context);
};
