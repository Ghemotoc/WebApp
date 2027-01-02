/**
 * Search and share words for some of the app's own pages: Discover ("/discover") and the forums'
 * list ("/forums") (bundle SEO-FIX-2; Search Console, 4 Dec 2026), and the contact page
 * ("/contact", SEO-FIX-5; Bing Webmaster Tools, 14 Dec 2026: no title of its own, no words).
 *
 * Why it exists: both pages are open to search engines (GROWTH-4, Robert, 26 Nov 2026: "Google
 * and Bing may index Discover ... public forum threads") and both are in the sitemap, but they went
 * out as the bare app page: the product's name as the title, no description, no canonical link and
 * no words before the app starts. The help centre looked the same and Google filed it as
 * "Duplicate without user-selected canonical" (fixed in SEO-FIX-1); these two pages would go the
 * same way.
 * What it writes: the same title, introduction and heading the app's own screens show
 * (DiscoverPage's ReadHeader reads discovery:discover.title and discover.intro; ForumsPage reads
 * forums:title and intro). They are interface text, so they come from the locale files. LANG-2
 * (Robert, 17 Dec 2026: English is the default, other languages on top): the plain address is the
 * English page ("/discover") and "/ro/discover" the Romanian one, each naming itself canonical
 * with hreflang links to the other; since S1-E18-02 the same goes for every open language, its
 * words from server/page-texts.ts (server/app-page-language.ts). Staff overrides of interface text
 * (S1-E11-18) aren't read: the app lays them over these words as soon as it starts.
 * Who calls it: functions/discover/index.ts, functions/forums/[[path]].ts, functions/contact.ts,
 * functions/classics.ts, functions/prompts/[[path]].ts and functions/spaces/[[path]].ts on Cloudflare Pages, and server/pages-functions-plugin.ts locally.
 * What it calls: nothing outside the page; it reuses the tag writers in server/website-head.ts and
 * server/link-preview.ts. It needs no database, so it can't fail on one.
 * Never logged: the request or the visitor (CLAUDE.md rule 12).
 */
import englishDiscovery from '../src/locales/en/discovery.json';
import englishForums from '../src/locales/en/forums.json';
import englishContact from '../src/locales/en/contact.json';
import { promptsPage as englishPrompts } from '../src/locales/en/hub.json';
import englishSpaces from '../src/locales/en/spaces.json';
import romanianDiscovery from '../src/locales/ro/discovery.json';
import romanianForums from '../src/locales/ro/forums.json';
import romanianContact from '../src/locales/ro/contact.json';
import { promptsPage as romanianPrompts } from '../src/locales/ro/hub.json';
import romanianSpaces from '../src/locales/ro/spaces.json';
import {
  appPageAddressOf,
  appPageAlternates,
  appPagePathIn,
  closedLanguageForward,
  openLanguagesFrom,
  type AppPageLanguage,
  type OpenLanguagesHost,
} from './app-page-language.ts';
import { searchTitleExtras } from '../src/lib/searchTitleWords';
import { injectIntoHead, injectIntoRoot, siteNameOf } from './link-preview.ts';
import { pageTextsIn } from './page-texts.ts';
import { previewLanguageFor, withLanguageInSharedAddress } from './preview-language.ts';
import {
  documentTitleOf,
  visibleWordsHtml,
  websiteHeadTags,
  withLanguage,
  withMarkedTitle,
  type WebsiteHead,
} from './website-head.ts';

/** The app pages this file writes a head for (contact since SEO-FIX-5, classics since H1-1, spaces since
 * S1-E11-58, the writing prompts since S1-E11-107). */
export type AppPage =
  | 'discover'
  | 'forums'
  | 'contact'
  | 'classics'
  | 'spaces'
  /** /prompts while the library of prompts is empty; server/prompts-head.ts writes it otherwise. */
  | 'prompts'
  /** The prompts of the past weeks with their stories (S1-E11-129). */
  | 'earlierPrompts';

/** Each page's own address: the canonical link always points here, never at a copy with a query. */
const appPagePaths: Record<AppPage, string> = {
  discover: '/discover',
  forums: '/forums',
  contact: '/contact',
  classics: '/classics',
  spaces: '/spaces',
  prompts: '/prompts',
  earlierPrompts: '/prompts/earlier',
};

/**
 * The pages with an address in English only, so they name no other language (S1-E1-13). Their link
 * may ask for its preview in another one ("/classics?lang=sv", S1-E18-40).
 */
const englishOnlyPages: readonly AppPage[] = ['classics', 'spaces'];

/** What the handler needs from its host (Cloudflare or the local plugin). */
export interface AppPageHeadHost extends OpenLanguagesHost {
  /** The app's index.html as the host would serve it. */
  fetchIndexHtml: () => Promise<Response>;
}

/**
 * Reads which app page a path is.
 *
 * @param pathname - the request's path, for example "/discover", "/ro/discover" or "/forums/"
 * @returns "discover", "forums", "contact", "classics", "spaces", "prompts" or "earlierPrompts" for those addresses exactly (in English or under
 *   "/ro", LANG-2), or null for anything else (a forum, a thread, a category list: they keep
 *   their own handling or none)
 */
export function parseAppPageAddress(pathname: string): AppPage | null {
  // The language in front, if any.
  const address = appPageAddressOf(pathname);
  if (address === null) return null;
  // A trailing slash is the same page.
  const trimmed = address.path.replace(/\/+$/, '');
  if (trimmed === appPagePaths.discover) return 'discover';
  if (trimmed === appPagePaths.forums) return 'forums';
  if (trimmed === appPagePaths.contact) return 'contact';
  if (trimmed === appPagePaths.classics) return 'classics';
  if (trimmed === appPagePaths.spaces) return 'spaces';
  if (trimmed === appPagePaths.prompts) return 'prompts';
  if (trimmed === appPagePaths.earlierPrompts) return 'earlierPrompts';
  return null;
}

/**
 * Builds the head for one app page from the locale files of its language.
 *
 * @param page - Discover, the forums' list or Contact us
 * @param language - the page's language ("en" at the plain address, "ro" under "/ro")
 * @returns the head: the tab title and share title are the page's name ("Citește",
 *   "Împreună"), the description is its introduction and the visible heading the screen's own;
 *   the heading and introduction also go into the first HTML as
 *   real text, as GROWTH-1 does for the website pages. "{{productName}}" stays in the words;
 *   the tag writers put the site's name in.
 * Errors: none.
 */
export function appPageHead(page: AppPage, language: AppPageLanguage): WebsiteHead {
  // Step 1: the words the page's own screen shows. Read's tab title is its name ("Citește");
  // since NEWLOOK-4 (board A04) its heading is "Povești, poezii, piese și eseuri." and its lead
  // line the introduction, here without the classics count, which only the live page knows.
  const words = appPageWords(page, language);
  // Step 2: the head. The pages are always listed: there is no switch that hides them.
  return {
    title: words.title,
    tabTitle: words.title,
    description: words.intro,
    language,
    isHidden: false,
    homeExtras: null,
    picture: page,
    visible: { heading: words.heading, paragraphs: [words.intro, ...words.more] },
  };
}

/**
 * Discover's words, which the classics page takes its own from too.
 *
 * @param language - the page's language
 * @returns discovery.json in that language, with English for a text it doesn't have
 */
function discoveryWordsIn(language: AppPageLanguage) {
  return pageTextsIn(language, 'discovery', { en: englishDiscovery, ro: romanianDiscovery });
}

/**
 * The words of the page with the weekly prompts and their stories (S1-E11-107). Its title in search is a sentence of its own
 * ("Writing prompts and the stories people wrote from them"), as PromptsPage's tab shows it.
 *
 * @param language - the page's language
 * @returns its title, heading and introduction
 */
function promptsWordsIn(language: AppPageLanguage): AppPageWords {
  const { promptsPage } = pageTextsIn(language, 'hub', {
    en: { promptsPage: englishPrompts },
    ro: { promptsPage: romanianPrompts },
  });
  return {
    title: promptsPage.searchTitle,
    heading: promptsPage.pageTitle,
    intro: promptsPage.intro,
    more: [],
  };
}

/** The words of one app page: its title, heading, introduction and any more paragraphs. */
interface AppPageWords {
  title: string;
  heading: string;
  intro: string;
  more: string[];
}

/**
 * The words one app page's own screen shows, from the locale files of its language.
 *
 * @param page - the app page
 * @param language - the page's language
 * @returns its title, heading, introduction and any more paragraphs the screen shows
 */
function appPageWords(page: AppPage, language: AppPageLanguage): AppPageWords {
  if (page === 'discover') {
    const discovery = discoveryWordsIn(language);
    return {
      title: discovery.discover.title,
      heading: discovery.discover.heading,
      intro: discovery.discover.introNoClassics,
      more: [],
    };
  }
  if (page === 'forums') {
    const { title, intro } = pageTextsIn(language, 'forums', {
      en: englishForums,
      ro: romanianForums,
    });
    return { title, heading: title, intro, more: [] };
  }
  // S1-E11-58: the spaces list went out with the site's name as its whole title.
  if (page === 'spaces') {
    const { title, intro } = pageTextsIn(language, 'spaces', {
      en: { title: englishSpaces.title, intro: englishSpaces.intro },
      ro: { title: romanianSpaces.title, intro: romanianSpaces.intro },
    });
    return { title, heading: title, intro, more: [] };
  }
  if (page === 'prompts' || page === 'earlierPrompts') return promptsWordsIn(language);
  // H1-1: the classics page had no first HTML at all, so crawlers saw no title words and no
  // <h1>. Its heading here is the one ClassicsHero shows, and its lead line is the one without the
  // count, which only the live page knows (S1-E20-01), in the page's language (English
  // at the plain address since LANG-1).
  if (page === 'classics') {
    const words = discoveryWordsIn(language).classicsPage;
    return { title: words.kicker, heading: words.title, intro: words.leadNoCount, more: [] };
  }
  // SEO-FIX-5: the contact page's name, its two-line heading as one and
  // its two notes (reporting and how long a reply takes), as ContactPage shows them.
  const contact = pageTextsIn(language, 'contact', { en: englishContact, ro: romanianContact });
  const notes = contact.notes;
  return {
    title: contact.pageName,
    // French breaks its heading at a hyphen ("Écris-" and "nous."), which takes no space after it.
    heading: `${contact.titleLine1} ${contact.titleLine2}`.replace('- ', '-'),
    intro: contact.lead,
    more: [`${notes.reportTitle} ${notes.reportText}`, `${notes.timeTitle}. ${notes.timeText}`],
  };
}

/**
 * Puts the site's name into a head's words ("{{productName}}" in the locale text), so the
 * description tags read as the app shows them.
 *
 * @param head - the page's head
 * @param siteName - the site's name from index.html
 * @returns the head with the name filled in (the visible words are filled in by visibleWordsHtml)
 */
function withSiteName(head: WebsiteHead, siteName: string): WebsiteHead {
  const named = (text: string) => text.replaceAll('{{productName}}', siteName);
  return { ...head, title: named(head.title), description: named(head.description) };
}

/**
 * The extra words in an app page's search title.
 *
 * @param page - the app page
 * @param language - the page's language
 * @returns the words of seo.json; none for the writing prompts, whose title is a sentence already
 */
function titleExtrasOf(page: AppPage, language: string): string[] {
  if (page === 'prompts' || page === 'earlierPrompts') return [];
  return searchTitleExtras(page, language);
}

/**
 * Answers a request for Discover or the forums' list with the app's page and its head tags.
 *
 * @param request - the incoming GET request
 * @param host - how to read index.html
 * @returns the page with its title, description, canonical link, share tags, <html lang> and
 *   visible words; an address in a closed language leads to the plain one (S1-E18-02); any other
 *   address, or an index.html that didn't load, goes out unchanged
 */
export async function handleAppPage(request: Request, host: AppPageHeadHost): Promise<Response> {
  // Step 1: the page itself; anything but these two addresses goes out as it is.
  const url = new URL(request.url);
  const [page, openLanguages] = await Promise.all([host.fetchIndexHtml(), openLanguagesFrom(host)]);
  const appPage = parseAppPageAddress(url.pathname);
  if (appPage === null || !page.ok) return page;
  const forward = closedLanguageForward(url, openLanguages);
  if (forward !== null) return forward;
  // The address says the language; a page with one address takes the link's ("?lang=sv").
  const hasOneAddress = englishOnlyPages.includes(appPage);
  const language = hasOneAddress
    ? await previewLanguageFor(url, { findOpenLanguages: async () => openLanguages }, null)
    : (appPageAddressOf(url.pathname)?.language ?? 'en');
  const html = await page.text();
  const headers = new Headers(page.headers);
  headers.set('Content-Type', 'text/html; charset=utf-8');
  // The page's text changes, so the static file's length and version tag no longer apply.
  headers.delete('Content-Length');
  headers.delete('ETag');
  // Step 2: the tags. The canonical address carries no query (no tracking codes, S1-E4-05).
  const siteName = siteNameOf(html);
  const head = withSiteName(appPageHead(appPage, language), siteName);
  // LANG-2: canonical in the page's own language, with hreflang links to every open one.
  const path = appPagePaths[appPage];
  const plainTags = websiteHeadTags(head, {
    url: `${url.origin}${hasOneAddress ? path : appPagePathIn(language, path)}`,
    siteName,
    origin: url.origin,
    // S1-E1-13: a page with no Romanian address must not name one.
    ...(hasOneAddress ? {} : { alternates: appPageAlternates(url.origin, path, openLanguages) }),
  });
  // Facebook takes the preview from the shared address, so that one keeps the link's language.
  const tags = hasOneAddress ? withLanguageInSharedAddress(plainTags, url, language) : plainTags;
  const titled = withMarkedTitle(
    withLanguage(html, head.language),
    // SEO-FIX-4: "Citește · Povești, poezii și clasici gratuite · SiteName", about 50 to 60
    // characters, instead of the page's name alone.
    documentTitleOf(head, siteName, titleExtrasOf(appPage, head.language)),
    siteName,
  );
  const changed = injectIntoHead(titled, null, tags);
  // Step 3: the page's own heading and introduction as real text in the first HTML (GROWTH-1).
  const withWords = injectIntoRoot(changed, visibleWordsHtml(head.visible, siteName));
  return new Response(withWords, { status: page.status, headers });
}
