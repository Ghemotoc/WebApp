/**
 * The head and first words of a classic writer's page, "/authors/<slug>" and "/ro/authors/<slug>"
 * (story S1-E5-17).
 *
 * It writes into the app's index.html, before any script runs:
 * - the title and description, the same words the screen uses (src/lib/pageHeadWords.ts): they
 *   promise the life and the fun fact only when the page has them;
 * - the canonical link and the links to the page in the other open languages (LANG-2);
 * - schema.org data: the page is about this person, with the years and Wikidata's page;
 * - the name, who the writer was, the biography and links to the works, for crawlers that never
 *   run JavaScript.
 * A writer with fewer than three works a visitor may open has no page: the database answers null
 * and the address answers 404. A slug that changed forwards for good.
 *
 * Who calls it: functions/authors/[slug].ts on Cloudflare Pages, server/language-pages-function.ts
 * through it, and server/pages-functions-plugin.ts locally. What it calls: classic_author_page()
 * and browse_stories() with the public anon key, and the shared tag writers.
 * Never logged: the request or the visitor (CLAUDE.md rule 12).
 */
import englishDiscovery from '../src/locales/en/discovery.json';
import englishReading from '../src/locales/en/reading.json';
import romanianDiscovery from '../src/locales/ro/discovery.json';
import romanianReading from '../src/locales/ro/reading.json';
import {
  biographyLanguages,
  classicAuthorHeadFacts,
  type ClassicAuthorTextsByLanguage,
} from '../src/lib/classicAuthorTexts.ts';
import { classicAuthorPageHeadWords } from '../src/lib/pageHeadWords.ts';
import {
  appPageAddressOf,
  appPageAlternates,
  appPagePathIn,
  closedLanguageForward,
  openLanguagesFrom,
  type AppPageLanguage,
  type OpenLanguagesHost,
} from './app-page-language.ts';
import {
  escapeHtml,
  injectIntoHead,
  injectIntoRoot,
  siteNameOf,
  type DatabaseSettings,
} from './link-preview.ts';
import { missingPageAnswer } from './missing-page.ts';
import { readForPage, standInPage } from './page-read.ts';
import { pageTextsIn } from './page-texts.ts';
import {
  visibleWordsHtml,
  websiteHeadTags,
  withLanguage,
  withMarkedTitle,
  type WebsiteHead,
} from './website-head.ts';

/** A writer page's address. */
export interface AuthorAddress {
  slug: string;
  language: AppPageLanguage;
}

/** One work the first HTML links to. */
interface AuthorWork {
  title: string;
  slug: string;
}

/** What the head needs from the database's answer. */
export interface AuthorHead {
  slug: string;
  name: string;
  birthYear: number | null;
  diedYear: number | null;
  texts: ClassicAuthorTextsByLanguage;
  wikidataId: string | null;
  worksCount: number;
  /** The work to start with, then the first of the others. */
  works: [AuthorWork, ...AuthorWork[]];
}

/** The page's address changed. */
export interface MovedAuthor {
  movedTo: string;
}

/** What the handler needs from its host (Cloudflare or the local plugin). */
export interface AuthorHeadHost extends OpenLanguagesHost {
  /** The app's index.html as the host would serve it. */
  fetchIndexHtml: () => Promise<Response>;
  /** The page's head, the address it moved to, or null when a visitor finds no page there. */
  findHead: (slug: string, language: AppPageLanguage) => Promise<AuthorHead | MovedAuthor | null>;
}

/**
 * Reads the address.
 *
 * @param pathname - the request's path
 * @returns the slug and the language, or null for any other address
 */
export function parseAuthorAddress(pathname: string): AuthorAddress | null {
  const address = appPageAddressOf(pathname);
  const slug = /^\/authors\/([a-z0-9-]{1,120})\/?$/.exec(address?.path ?? '')?.[1];
  return address === null || slug === undefined ? null : { slug, language: address.language };
}

/** The page as classic_author_page() answers it, as far as the head reads it. */
interface AuthorPageRow {
  id: string;
  slug: string;
  name: string;
  birth_year: number | null;
  died_year: number | null;
  texts: ClassicAuthorTextsByLanguage;
  wikidata_id: string | null;
  works_count: number;
  best: AuthorWork;
}

/**
 * Calls one public database function as a visitor.
 *
 * @param settings - the database's address and public key
 * @param call - the function's name, its arguments and the page's language, which decides the
 *   translation a work is shown in
 * @returns the answer
 * @throws when the database can't be reached or refuses
 */
async function askDatabase(
  settings: DatabaseSettings,
  call: { name: string; body: Record<string, unknown>; language: string },
): Promise<unknown> {
  const response = await readForPage(settings, `${settings.supabaseUrl}/rest/v1/rpc/${call.name}`, {
    method: 'POST',
    headers: {
      apikey: settings.anonKey,
      Authorization: `Bearer ${settings.anonKey}`,
      'Content-Type': 'application/json',
      'Accept-Language': call.language,
    },
    body: JSON.stringify(call.body),
  });
  if (!response.ok) throw new Error(`${call.name} answered ${response.status}`);
  return response.json();
}

/** The most works the first HTML links to; the screen shows the same first twenty. */
const mostWorksLinked = 20;

/**
 * Reads what the head says.
 *
 * @param settings - the database's address and public key
 * @param slug - the writer's address name
 * @param language - the page's language
 * @returns the head, the address it moved to, or null when a visitor finds no page there
 * @throws when the page can't be read; the links to the other works may be missing instead
 */
export async function fetchAuthorHead(
  settings: DatabaseSettings,
  slug: string,
  language: AppPageLanguage,
): Promise<AuthorHead | MovedAuthor | null> {
  // Step 1: the page itself; the database decides whether there is one.
  const answer = (await askDatabase(settings, {
    name: 'classic_author_page',
    body: { author_slug: slug },
    language,
  })) as AuthorPageRow | { moved_to: string } | null;
  if (answer === null) return null;
  if ('moved_to' in answer) return { movedTo: answer.moved_to };
  // Step 2: the other works, as links. Without them the page still has its words.
  const others = await askDatabase(settings, {
    name: 'browse_stories',
    body: { list_kind: 'classic_author', list_key: answer.id, page_size: mostWorksLinked },
    language,
  }).catch(() => null);
  const listed = (others as { stories?: AuthorWork[] } | null)?.stories ?? [];
  const { best } = answer;
  return {
    slug: answer.slug,
    name: answer.name,
    birthYear: answer.birth_year,
    diedYear: answer.died_year,
    texts: answer.texts,
    wikidataId: answer.wikidata_id,
    worksCount: answer.works_count,
    works: [best, ...listed.filter((work) => work.slug !== best.slug)],
  };
}

/**
 * The website head: the title, the description and the words a crawler reads.
 *
 * @param head - the writer
 * @param language - the page's language
 * @returns the head the shared tag writers take
 */
function authorWebsiteHead(head: AuthorHead, language: AppPageLanguage): WebsiteHead {
  const facts = classicAuthorHeadFacts({ ...head, bestTitle: head.works[0].title }, language);
  const words = classicAuthorPageHeadWords(language, facts);
  // Who the writer was, then the biography the screen opens with; the description without them.
  const [firstLanguage] = biographyLanguages(head.texts, language);
  const lede = head.texts[language]?.lede ?? head.texts.en?.lede;
  const biography = firstLanguage === undefined ? undefined : head.texts[firstLanguage]?.bio;
  const written = [lede, ...(biography?.split(/\n\s*\n/) ?? [])].filter(
    (text) => text !== undefined,
  );
  return {
    title: words.title,
    tabTitle: words.title,
    description: words.description,
    language,
    isHidden: false,
    homeExtras: null,
    visible: {
      heading: head.name,
      paragraphs: written.length === 0 ? [words.description] : written,
    },
  };
}

/** Two words of the trail, the same as on the screen. */
function trailWords(language: AppPageLanguage): { read: string; classics: string } {
  return {
    read: pageTextsIn(language, 'reading', { en: englishReading, ro: romanianReading }).storyPage
      .breadcrumbDiscover,
    classics: pageTextsIn(language, 'discovery', { en: englishDiscovery, ro: romanianDiscovery })
      .classicsPage.kicker,
  };
}

/** Where the page stands: the site and the page's language. */
interface AuthorPageSite {
  origin: string;
  siteName: string;
  language: AppPageLanguage;
}

/**
 * A year as schema.org wants it: four digits, with a minus before Christ.
 *
 * @param year - the year; negative before Christ, or null
 * @returns "0700", "-0070" or undefined, which JSON leaves out
 */
function isoYear(year: number | null): string | undefined {
  if (year === null) return undefined;
  const digits = String(Math.abs(year)).padStart(4, '0');
  return year < 0 ? `-${digits}` : digits;
}

/**
 * The page's schema.org data.
 *
 * @param head - the writer
 * @param website - the page's title and description
 * @param site - the site and the page's language
 * @returns one script tag; "<" is escaped so no name can close it
 */
function authorDataTag(head: AuthorHead, website: WebsiteHead, site: AuthorPageSite): string {
  // Step 1: the addresses, each in the page's own language (LANG-2).
  const address = (path: string) => `${site.origin}${appPagePathIn(site.language, path)}`;
  const pageUrl = address(`/authors/${head.slug}`);
  const home = `${site.origin}/`;
  const words = trailWords(site.language);
  const trail = [
    { name: site.siteName, item: home },
    { name: words.read, item: address('/discover') },
    // The classics' page has one address in every language.
    { name: words.classics, item: `${site.origin}/classics` },
    { name: head.name, item: pageUrl },
  ];
  // Step 2: the page, the person it is about, the works and the trail.
  const data = {
    '@context': 'https://schema.org',
    '@type': 'CollectionPage',
    '@id': `${pageUrl}#page`,
    name: website.title,
    description: website.description,
    url: pageUrl,
    inLanguage: site.language,
    isPartOf: { '@id': `${home}#website` },
    about: {
      '@type': 'Person',
      name: head.name,
      birthDate: isoYear(head.birthYear),
      deathDate: isoYear(head.diedYear),
      sameAs:
        head.wikidataId === null ? undefined : `https://www.wikidata.org/wiki/${head.wikidataId}`,
    },
    mainEntity: {
      '@type': 'ItemList',
      numberOfItems: head.worksCount,
      itemListElement: head.works.map((work, index) => ({
        '@type': 'ListItem',
        position: index + 1,
        url: `${site.origin}/s/${encodeURIComponent(work.slug)}`,
        name: work.title,
      })),
    },
    breadcrumb: {
      '@type': 'BreadcrumbList',
      itemListElement: trail.map((step, index) => ({
        '@type': 'ListItem',
        position: index + 1,
        ...step,
      })),
    },
  };
  const json = JSON.stringify(data).replaceAll('<', '\\u003c');
  return `<script type="application/ld+json">${json}</script>`;
}

/**
 * The first HTML's words: the name, the texts and a link to each work.
 *
 * @param head - the writer
 * @param website - the page's words
 * @param siteName - the site's name
 * @returns the HTML
 */
function authorWordsHtml(head: AuthorHead, website: WebsiteHead, siteName: string): string {
  const links = head.works
    .map(
      (work) =>
        `<li><a href="/s/${encodeURIComponent(work.slug)}">${escapeHtml(work.title)}</a></li>`,
    )
    .join('');
  const words = visibleWordsHtml(website.visible, siteName);
  return words.replace('</main>', () => `<ul>${links}</ul></main>`);
}

/**
 * Writes the writer's head and words into index.html.
 *
 * @param html - the app's index.html
 * @param head - the writer
 * @param page - the site's origin, the language, the open languages, the status and the headers
 * @returns the answer
 */
function authorResponse(
  html: string,
  head: AuthorHead,
  page: {
    origin: string;
    language: AppPageLanguage;
    openLanguages: readonly AppPageLanguage[];
    status: number;
    headers: Headers;
  },
): Response {
  const siteName = siteNameOf(html);
  const website = authorWebsiteHead(head, page.language);
  const path = `/authors/${head.slug}`;
  const tags = websiteHeadTags(website, {
    url: `${page.origin}${appPagePathIn(page.language, path)}`,
    siteName,
    origin: page.origin,
    alternates: appPageAlternates(page.origin, path, page.openLanguages),
  });
  const site = { origin: page.origin, siteName, language: page.language };
  const titled = withMarkedTitle(withLanguage(html, page.language), website.title, siteName);
  const withTags = injectIntoHead(
    titled,
    null,
    `${tags}\n    ${authorDataTag(head, website, site)}`,
  );
  const withWords = injectIntoRoot(withTags, authorWordsHtml(head, website, siteName));
  return new Response(withWords, { status: page.status, headers: page.headers });
}

/**
 * Answers a request for a classic writer's page.
 *
 * @param request - the incoming GET request
 * @param host - how to read index.html, the open languages and the head
 * @returns the page with its tags and words; a forward for a closed language or a changed address;
 *   404 when a visitor finds no page there; unchanged when the database can't be reached
 */
export async function handleAuthorPage(request: Request, host: AuthorHeadHost): Promise<Response> {
  // Step 1: the page itself; anything but a writer's address goes out as it is.
  const url = new URL(request.url);
  const address = parseAuthorAddress(url.pathname);
  const [page, openLanguages] = await Promise.all([host.fetchIndexHtml(), openLanguagesFrom(host)]);
  if (address === null || !page.ok) return page;
  // A closed language's address leads to the plain one (S1-E18-02).
  const forward = closedLanguageForward(url, openLanguages);
  if (forward !== null) return forward;
  const html = await page.text();
  const headers = new Headers(page.headers);
  headers.set('Content-Type', 'text/html; charset=utf-8');
  // The page's text changes, so the static file's length and version tag no longer apply.
  headers.delete('Content-Length');
  headers.delete('ETag');
  // Step 2: the writer; when the database can't be reached, the page still loads, unchanged.
  let head: AuthorHead | MovedAuthor | null;
  try {
    head = await host.findHead(address.slug, address.language);
  } catch {
    console.warn('Author head: the database could not be reached; the page went out without tags.');
    return standInPage(html, page.status, headers);
  }
  // Step 3: no page for this name (fewer than three works, a collection, nobody): 404.
  if (head === null) return missingPageAnswer(html, headers);
  // Step 4: a name whose address changed forwards for good.
  if ('movedTo' in head) {
    const newPath = appPagePathIn(address.language, `/authors/${head.movedTo}`);
    return new Response(null, { status: 301, headers: { Location: `${newPath}${url.search}` } });
  }
  // Step 5: the tags, the title and the words.
  const { language } = address;
  const { status } = page;
  return authorResponse(html, head, {
    origin: url.origin,
    language,
    openLanguages,
    status,
    headers,
  });
}
