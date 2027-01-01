/**
 * The sitemap and the robots file (story S1-E11-38; bundle SEO-1c).
 *
 * Why it exists: search engines find a site's pages from /sitemap.xml and read /robots.txt first
 * to learn what they may crawl. Both are built on request, so a new story or help page is listed
 * the moment it goes live, and the site's own address is never written into a file (CLAUDE.md:
 * names and domains are settings): every address is the request's own origin plus a path.
 * - /sitemap.xml is a sitemap index (SITEMAP-1, 28 Nov 2026): it points to /sitemaps/1.xml,
 *   /sitemaps/2.xml and so on, each holding sitemap_page_size() addresses, so the sitemap keeps
 *   working however many books the site has (Robert, 28 Nov 2026, 19:44 UTC: "it will be even
 *   larger if it becomes popular"). The addresses are what sitemap_entries() lists: the home page,
 *   Discover, the help centre and its live help pages, live landing pages and public stories, never
 *   anything private, unlisted, class-only, app-only, hidden by a moderator or hidden from search
 *   engines by staff. The database keeps a copy rebuilt every hour (sitemap_rows), so an answer
 *   never waits for a walk through the whole site.
 * - /robots.txt points to the sitemap and keeps crawlers out of the staff site, the writing
 *   screens and every member's own screens. AI search crawlers read what search engines read
 *   except writers' chapters and members' profiles (GEO-1, Robert, 15 Dec 2026, widening
 *   GROWTH-4 of 26 Nov 2026); crawlers that only gather AI training data read the public-domain
 *   classics' chapters and nothing else (GEO-1, narrowing LEGAL-1). A Cloudflare preview copy of the site
 *   (<preview>.<project>.pages.dev) tells every crawler to stay out, so a pull request's preview is
 *   never listed next to the real site.
 * Who calls it: functions/sitemap.xml.ts and functions/robots.txt.ts on Cloudflare Pages, and
 * server/pages-functions-plugin.ts locally.
 * What it calls: the Supabase REST endpoints /rest/v1/rpc/sitemap_files, sitemap_file and
 * sitemap_classic_slugs with the public anon key. Each answers one JSON value, so the database's
 * limit of 1,000 rows per answer never cuts the list short.
 * Never logged: the request or the visitor (CLAUDE.md rule 12).
 */
import { forwardOfMovedPage } from '../src/features/guides/lib/movedHelpPages.ts';
import { isAppPagePath, type AppPageLanguage } from '../src/lib/appPageLanguages.ts';
import { isRestingPagePath } from '../src/lib/restingPages.ts';
import { olderAddressForward } from '../src/lib/websitePlace.ts';
import { openLanguagesFrom, type OpenLanguagesHost } from './app-page-language.ts';
import { escapeHtml, type DatabaseSettings } from './link-preview.ts';
import { openLanguagesOf } from './open-languages.ts';
import { readForCrawlerFile } from './page-read.ts';

/** One address in the sitemap, as sitemap_file() answers it. */
export interface SitemapEntry {
  path: string;
  /** The day it last changed ("2026-11-11"), or null when that isn't known. */
  changed_on: string | null;
}

/**
 * Addresses crawlers are asked to stay out of: staff screens, writing and planning, and every
 * screen that belongs to one member (their settings, library, notifications, reports and so on).
 * Blocking them in robots.txt is a courtesy to crawlers, never the protection: every one of these
 * screens checks who is signed in, and the database checks again (architecture 1.1, principle 3).
 */
export const privatePathPrefixes = [
  '/api/',
  '/staff',
  '/write',
  '/plan',
  '/settings',
  '/library',
  '/notifications',
  '/messages',
  '/my-reports',
  '/moderator-mail',
  '/support',
  '/certificates',
  '/class',
  '/canva',
  '/design',
  '/search',
  '/delete-account',
  '/age-check',
  '/parent-consent',
  '/data-request',
  '/teacher-check',
  '/unsubscribe',
] as const;

/**
 * Addresses inside a private prefix that are still open to search engines: one public reading
 * list (GROWTH-3), which sits under /library like the member's own Library.
 */
export const publicPathsInsidePrivate = ['/library/lists/'] as const;

/**
 * Addresses under an open prefix that only a member can use: starting a space, and a space's
 * tools. A space's own page and its threads stay open; each one tells search engines whether it
 * may be listed (server/space-head.ts).
 */
export const memberOnlySpacePaths = [
  '/spaces/new',
  '/spaces/*/new',
  '/spaces/*/settings',
  '/spaces/*/stories',
  '/spaces/*/points',
  '/spaces/*/competition',
  '/spaces/*/certificates',
  '/spaces/*/members',
  '/spaces/*/log',
  '/forums/*/new',
  '/forums/search',
] as const;

/**
 * The crawlers that gather text for AI tools that answer people (AI search and assistants), by the
 * name each one gives in robots.txt. Since GEO-1 (Robert, 15 Dec 2026, 06:24 UTC: "the main story
 * pages are accessible to all, so yes + all classics are available to AI tools, robots, all") they
 * may read every page search engines may read, except what aiCrawlerClosedPaths keeps from them:
 * the platform's own pages (home, landing pages, help, guides, legal), story pages with their
 * blurbs, Discover, forums and public spaces, and every classic's chapters. Before GEO-1 they could
 * read only story pages, Discover, forums, spaces and guides (GROWTH-4; Robert, 26 Nov 2026), so
 * AI tools couldn't read what the platform itself is. A crawler obeys the most specific group that
 * names it, so their group repeats the private list.
 */
export const aiCrawlerNames = [
  'ChatGPT-User',
  'OAI-SearchBot',
  'Claude-User',
  'Claude-SearchBot',
  'PerplexityBot',
  'Perplexity-User',
  'Amazonbot',
  'DuckAssistBot',
  'MistralAI-User',
  // Reads pages for Meta AI's search answers (developers.facebook.com, Meta Web Crawlers).
  'meta-webindexer',
  // Builds a search index that AI agents ask (app.keenable.ai/bot).
  'KeenableBot',
] as const;

/**
 * The crawlers that only collect text to train AI models. They may read only the public-domain
 * classics' chapters (GEO-1; Robert, 15 Dec 2026, 06:24 UTC: classics "are available to AI tools,
 * robots, all"): a classic has no living author's rights to protect. Everything else stays closed:
 * the Terms promise that writing on the site is not used to train AI, and this group backs that
 * promise up (LEGAL-1; Robert, 1 Dec 2026, 01:32 UTC).
 */
export const aiTrainingCrawlerNames = [
  'GPTBot',
  'ClaudeBot',
  'anthropic-ai',
  'Google-Extended',
  'Applebot-Extended',
  'CCBot',
  'Bytespider',
  'meta-externalagent',
  'cohere-ai',
  'cohere-training-data-crawler',
  'Diffbot',
  'AI2Bot',
  // The next two say on their own pages that they collect text for training
  // (elevenlabs.io/docs/bots, crawler.mirendil.dev/bot).
  'ElevenlabsCrawler',
  'MirendilBot',
] as const;

/**
 * What AI search crawlers may not read, on top of the private screens every crawler is kept out
 * of: a writer's chapters ("/s/<story>/" and anything after it; robotsTxt() opens each classic's
 * with a longer, winning rule). A story's front page (title, blurb, tags) and adult members'
 * profiles are open (GEO-1b; Robert, 15 Dec 2026, 06:50 UTC: "adult profiles should be open" and
 * "the content of their stories will not be given to AI, but the front pages yes"). An under-18's
 * profile still answers noindex with no words in its first HTML (server/profile-head.ts), so robots
 * needs no rule for it. Public reading lists stay closed: they sit under /library, which is private
 * for every crawler, and only the everyone group opens them again.
 */
export const aiCrawlerClosedPaths = ['/s/*/'] as const;

/**
 * The later parts of the story lists ("/discover/all/classics?page=3"), closed to AI search
 * crawlers (S1-E5-35, 26 Dec 2026). Each part asks the database for its 20 stories, about a second
 * a time, and these crawlers open tens of thousands of pages a day. They miss nothing: the sitemap
 * lists every story. Google and Bing may read the parts, because they go by the links.
 */
const laterListParts = '/*?page=';

/**
 * The most robots.txt may weigh, in bytes. Google reads the first 500 KiB (512,000 bytes) and
 * ignores the rest; this leaves a little room under it, enough for about 26,000 classics at 19
 * bytes each. Past this size the classics' lines are left out, never the closing rules: see
 * robotsTxt() (S1-E11-56, 23 Dec 2026: with 16,600 classics the live file was 619 KB, and every
 * closing rule came after the part that Google reads).
 */
export const ROBOTS_LONGEST_BYTES = 500_000;

/** One file in the sitemap index, as sitemap_files() answers it. */
export interface SitemapFile {
  /** The file's number, from 1: /sitemaps/<page>.xml. */
  page: number;
  /** The newest change of any address in the file ("2026-11-28"), or null when unknown. */
  changed_on: string | null;
}

/**
 * Calls one of the sitemap's database functions and reads its one JSON answer.
 *
 * @param settings - the Supabase address and public anon key
 * @param functionName - sitemap_files, sitemap_file or sitemap_classic_slugs
 * @param body - the function's inputs
 * @returns the parsed answer
 * Errors: throws when the database answers with an error or can't be reached.
 */
async function callSitemapFunction(
  settings: DatabaseSettings,
  functionName: string,
  body: Record<string, unknown>,
): Promise<unknown> {
  const response = await readForCrawlerFile(`${settings.supabaseUrl}/rest/v1/rpc/${functionName}`, {
    method: 'POST',
    headers: {
      apikey: settings.anonKey,
      Authorization: `Bearer ${settings.anonKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(body),
  });
  if (!response.ok) throw new Error(`${functionName} answered ${response.status}`);
  return response.json();
}

/**
 * How the handler reads the sitemap from the Supabase database (Cloudflare and local alike).
 *
 * @param settings - the Supabase address and public anon key
 * @returns the reads handleSitemapFiles() needs
 */
export function databaseSitemapHost(settings: DatabaseSettings): SitemapHost {
  return {
    findFiles: async () =>
      (await callSitemapFunction(settings, 'sitemap_files', {})) as SitemapFile[],
    findFile: async (page) =>
      (await callSitemapFunction(settings, 'sitemap_file', {
        page_number: page,
      })) as SitemapEntry[],
    findClassicSlugs: async () =>
      (await callSitemapFunction(settings, 'sitemap_classic_slugs', {})) as string[],
    findOpenLanguages: () => openLanguagesOf(settings),
  };
}

/**
 * The names for characters (S1-E3-28, S1-E3-34) and the writing prompts (S1-E11-129) under their main pages.
 * The database lists each of them in the
 * languages it says enough in, "/ro" in front, so nobody adds a copy here.
 */
const listedInEachLanguage = /^\/(?:character-(?:last-)?names|prompts)\/./;

/**
 * Adds the copies of every app page in the other open languages right after its English one (LANG-2;
 * Robert, 17 Dec 2026: English at the plain address, Romanian under "/ro"; S1-E18-02 for the rest). The database lists each page once,
 * at its plain address; the copies follow the same rule as the pages' hreflang links
 * (server/app-page-language.ts).
 *
 * @param entries - the addresses the database listed
 * @param openLanguages - the languages that have pages
 * @returns the same addresses, each app page followed by its copy in every other open language
 */
export function withAppPageLanguageCopies(
  entries: readonly SitemapEntry[],
  openLanguages: readonly AppPageLanguage[],
): SitemapEntry[] {
  const prefixed = openLanguages.filter((language) => language !== 'en');
  return entries.flatMap((entry) => {
    if (!isAppPagePath(entry.path) || listedInEachLanguage.test(entry.path)) return [entry];
    const copies = prefixed.map((language) => ({
      ...entry,
      path: `/${language}${entry.path}`,
    }));
    return [entry, ...copies];
  });
}

/**
 * Turns every listed address into its final one (S1-E11-62). The database still writes the
 * website's pages with a country in front ("/ro/en/guides"), an older form that forwards since
 * LANG-1. A search engine should get the address the page lives at ("/guides").
 *
 * @param entries - the addresses the database listed
 * @returns the final addresses in the same order, each once, with the latest day it changed,
 *   without the pages that rest
 */
export function withFinalAddresses(entries: readonly SitemapEntry[]): SitemapEntry[] {
  const byPath = new Map<string, SitemapEntry>();
  for (const entry of entries) {
    // Step 1: the address without its country, then the guide a moved page leads to.
    const current = olderAddressForward(entry.path) ?? entry.path;
    const path = forwardOfMovedPage(current) ?? current;
    // A page that rests leads to the home page, which is listed already (S1-E20-19).
    if (isRestingPagePath(path)) continue;
    // Step 2: two old addresses can lead to one page; it is listed once, with the later day.
    const listed = byPath.get(path);
    const isNewer = (entry.changed_on ?? '') > (listed?.changed_on ?? '');
    if (listed === undefined || isNewer) byPath.set(path, { ...entry, path });
  }
  return [...byPath.values()];
}

/**
 * Writes the sitemap file (the sitemaps.org format search engines read).
 *
 * @param entries - the addresses
 * @param origin - the site's origin, for example "https://example.com"
 * @param openLanguages - the languages that have pages; English and Romanian when left out
 * @returns the XML text
 */
export function sitemapXml(
  entries: readonly SitemapEntry[],
  origin: string,
  openLanguages: readonly AppPageLanguage[] = ['en', 'ro'],
): string {
  const listed = withAppPageLanguageCopies(withFinalAddresses(entries), openLanguages);
  const urls = listed.map((entry) => {
    // Every address is escaped: a path is checked by the database, but an "&" must still be
    // written "&amp;" in XML.
    const lastModified =
      entry.changed_on === null ? '' : `<lastmod>${escapeHtml(entry.changed_on)}</lastmod>`;
    return `  <url><loc>${escapeHtml(`${origin}${entry.path}`)}</loc>${lastModified}</url>`;
  });
  return [
    '<?xml version="1.0" encoding="UTF-8"?>',
    '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">',
    ...urls,
    '</urlset>',
    '',
  ].join('\n');
}

/**
 * Writes the sitemap index: the list of sitemap files (the sitemaps.org format for large sites).
 *
 * @param files - the files, from sitemap_files()
 * @param origin - the site's origin, for example "https://example.com"
 * @returns the XML text
 */
export function sitemapIndexXml(files: readonly SitemapFile[], origin: string): string {
  const lines = files.map((file) => {
    const lastModified =
      file.changed_on === null ? '' : `<lastmod>${escapeHtml(file.changed_on)}</lastmod>`;
    return `  <sitemap><loc>${escapeHtml(`${origin}/sitemaps/${file.page}.xml`)}</loc>${lastModified}</sitemap>`;
  });
  return [
    '<?xml version="1.0" encoding="UTF-8"?>',
    '<sitemapindex xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">',
    ...lines,
    '</sitemapindex>',
    '',
  ].join('\n');
}

/**
 * The file number in a sitemap file's address: 3 for "/sitemaps/3.xml".
 *
 * @param pathname - the request's path
 * @returns the number, or null when the path isn't a sitemap file's
 */
export function sitemapPageFrom(pathname: string): number | null {
  const match = /^\/sitemaps\/([1-9][0-9]{0,5})\.xml$/.exec(pathname);
  return match?.[1] === undefined ? null : Number(match[1]);
}

/**
 * Whether an address is a Cloudflare preview of the site (one pull request's copy), which must
 * never be listed: "<preview>.<project>.pages.dev" has four parts, the real "<project>.pages.dev"
 * three.
 *
 * @param hostname - the request's host name
 * @returns true for a preview copy
 */
export function isPreviewHost(hostname: string): boolean {
  return hostname.endsWith('.pages.dev') && hostname.split('.').length > 3;
}

/**
 * The text and data mining reservation, as comment lines at the top of robots.txt: rights are
 * reserved under the EU copyright directive (Directive (EU) 2019/790, art. 4(3)), and the Terms
 * promise that writers' work is never used to train AI (Robert, 30 Nov 2026, LEGAL thread). The
 * machine-readable forms are the tdm-reservation header (server/security-headers.ts) and
 * /.well-known/tdmrep.json; these lines say the same to whoever reads the file.
 */
export const tdmReservationLines = [
  '# Text and data mining: all rights reserved under Article 4(3) of Directive (EU) 2019/790.',
  "# Members' chapters on this site may not be mined or used to train AI. See /.well-known/tdmrep.json.",
  "# A story's front page (title, blurb, tags) and adult profiles may be read by AI tools.",
  '# Public-domain classics are free for every crawler that a line below opens them to.',
  '# A summary of the site for AI tools: /llms.txt',
  '',
];

/** How many bytes a text weighs when it is sent. */
function bytesOf(text: string): number {
  return new TextEncoder().encode(text).length;
}

/**
 * The line that opens one classic's chapters to an AI crawler, as short as it can be.
 *
 * A story's address ends in six random characters (story_slug_for() in the database), which no two
 * stories share in practice, so they are enough to name it: "Allow: /s/*lbd7k2" and a slash instead
 * of the whole title, about 19 bytes instead of 36 (S1-E11-56). The slash at the end ties the
 * characters to the end of the story's own part of the address.
 *
 * @param slug - the classic's address, for example "goblin-market-lbd7k2"
 * @returns the line; with the whole address for the few old classics without the six characters
 */
function classicLine(slug: string): string {
  const code = /-([a-z0-9]{6})$/.exec(slug)?.[1];
  return code === undefined ? `Allow: /s/${slug}/` : `Allow: /s/*${code}/`;
}

/**
 * The first classics whose lines fit in the room that is left.
 *
 * @param lines - one "Allow: /s/<classic>/" line per classic
 * @param room - the bytes left in the file
 * @returns as many lines as fit, from the start
 */
function linesThatFit(lines: string[], room: number): string[] {
  let used = 0;
  const firstTooMany = lines.findIndex((line) => {
    // Each line also takes one byte for its line end.
    used += bytesOf(line) + 1;
    return used > room;
  });
  return firstTooMany === -1 ? lines : lines.slice(0, firstTooMany);
}

/**
 * The rules for every crawler that no other group names (Google, Bing and the rest): everything but
 * the private screens, and where the sitemap is.
 *
 * @param origin - the site's origin
 * @param privateRules - the "Disallow" lines every crawler shares
 * @returns the group's lines
 */
function everyoneGroup(origin: string, privateRules: string[]): string[] {
  return [
    'User-agent: *',
    // The open exceptions first; the longest rule wins, so their order is for the reader.
    ...publicPathsInsidePrivate.map((path) => `Allow: ${path}`),
    ...privateRules,
    '',
    `Sitemap: ${origin}/sitemap.xml`,
  ];
}

/**
 * The rules for crawlers that only collect training data: the classics' chapters and the front
 * pages of stories, nothing else (GEO-1b; Robert, 15 Dec 2026, 06:50 UTC: a story's chapters never
 * go to AI, its front page may). "Allow: /s/" opens /s/<story>; the longer rule in
 * aiCrawlerClosedPaths keeps its chapters closed; each classic's own, longer allow wins over both.
 *
 * @param classicChapters - the classics' "Allow" lines, or none
 * @returns the group's lines
 */
function trainingGroup(classicChapters: string[]): string[] {
  const names = aiTrainingCrawlerNames.map((name) => `User-agent: ${name}`);
  const closedChapters = aiCrawlerClosedPaths.map((path) => `Disallow: ${path}`);
  return [...names, ...classicChapters, ...closedChapters, 'Allow: /s/', 'Disallow: /'];
}

/**
 * The rules for AI search crawlers: everything but the private screens, writers' chapters, the
 * later parts of the story lists and reading lists, with each classic's chapters opened again (classicLine() writes a longer
 * rule than the one in aiCrawlerClosedPaths, so it wins).
 *
 * @param classicChapters - the classics' "Allow" lines, or none
 * @param privateRules - the "Disallow" lines every crawler shares
 * @returns the group's lines
 */
function aiSearchGroup(classicChapters: string[], privateRules: string[]): string[] {
  return [
    ...aiCrawlerNames.map((name) => `User-agent: ${name}`),
    ...classicChapters,
    ...aiCrawlerClosedPaths.map((path) => `Disallow: ${path}`),
    `Disallow: ${laterListParts}`,
    ...privateRules,
  ];
}

/**
 * Writes the robots file.
 *
 * @param origin - the site's origin
 * @param hostname - the request's host name, to spot a preview copy
 * @param classicSlugs - the classics whose chapters every crawler may read
 *   (sitemap_classic_slugs()); none when the database can't be reached, so a classic's chapters
 *   then stay closed to AI crawlers until the next read
 * @returns the text of robots.txt, never longer than ROBOTS_LONGEST_BYTES
 */
export function robotsTxt(origin: string, hostname: string, classicSlugs: string[] = []): string {
  // Step 1: a preview copy keeps every crawler out, and points nowhere.
  if (isPreviewHost(hostname)) return 'User-agent: *\nDisallow: /\n';
  // Step 2: the rules every crawler shares: the private screens and a space's member-only tools.
  const privateRules = [...privatePathPrefixes, ...memberOnlySpacePaths].map(
    (prefix) => `Disallow: ${prefix}`,
  );
  // Step 3: the file for a given list of classics. The rules that close pages and the sitemap come
  // before the long list of AI search crawlers, so a crawler that stops early has read them.
  const fileWith = (forTraining: string[], forSearch: string[]) =>
    [
      ...tdmReservationLines,
      ...everyoneGroup(origin, privateRules),
      '',
      ...trainingGroup(forTraining),
      '',
      ...aiSearchGroup(forSearch, privateRules),
      '',
    ].join('\n');
  // Step 4: every classic opened for both kinds of AI crawler, when the file stays small enough.
  const classicChapters = classicSlugs.map(classicLine);
  const full = fileWith(classicChapters, classicChapters);
  if (bytesOf(full) <= ROBOTS_LONGEST_BYTES) return full;
  // Step 5: too long, so the training crawlers lose the classics first.
  // Step 6: the AI search crawlers keep every classic that fits, which is all of them up to about
  // 26,000. A closed writer's chapter matters more than an open classic (S1-E11-56).
  const roomLeft = ROBOTS_LONGEST_BYTES - bytesOf(fileWith([], []));
  const opened = linesThatFit(classicChapters, roomLeft);
  console.warn(`Robots: too many classics for the file; AI search got ${opened.length} of them.`);
  return fileWith([], opened);
}

/** What the handler needs from its host (Cloudflare or the local plugin). */
export interface SitemapHost extends OpenLanguagesHost {
  /** The sitemap index's files (sitemap_files()). */
  findFiles: () => Promise<SitemapFile[]>;
  /** The addresses in one file (sitemap_file()); empty past the end. */
  findFile: (page: number) => Promise<SitemapEntry[]>;
  /** The classics whose chapters AI crawlers may read (sitemap_classic_slugs()). */
  findClassicSlugs: () => Promise<string[]>;
}

/** The headers of an XML answer that caches may keep for an hour (a new page waits that long). */
const xmlHeaders = {
  'Content-Type': 'application/xml; charset=utf-8',
  'Cache-Control': 'public, max-age=3600',
};

/** The answer when the database can't be reached: crawlers come back later. */
function comeBackLater(): Response {
  console.warn('Sitemap: the database could not be reached; crawlers were asked to come back.');
  return new Response('', { status: 503, headers: { 'Retry-After': '3600' } });
}

/**
 * Answers GET /robots.txt.
 *
 * @param url - the request's address
 * @param host - how to read the classics' slugs
 * @returns the robots file; without the classics' chapters when the database can't be reached
 */
async function answerRobots(url: URL, host: SitemapHost): Promise<Response> {
  let classicSlugs: string[] = [];
  if (!isPreviewHost(url.hostname)) {
    try {
      classicSlugs = await host.findClassicSlugs();
    } catch {
      console.warn('Robots: the database could not be reached; no classic chapters were opened.');
    }
  }
  return new Response(robotsTxt(url.origin, url.hostname, classicSlugs), {
    headers: {
      'Content-Type': 'text/plain; charset=utf-8',
      'Cache-Control': 'public, max-age=3600',
    },
  });
}

/**
 * Answers GET /sitemap.xml, the index of sitemap files.
 *
 * @param url - the request's address
 * @param host - how to read the files
 * @returns the index; an empty one on a preview copy; 503 when the database can't be reached
 */
async function answerIndex(url: URL, host: SitemapHost): Promise<Response> {
  if (isPreviewHost(url.hostname)) {
    return new Response(sitemapIndexXml([], url.origin), { headers: xmlHeaders });
  }
  try {
    return new Response(sitemapIndexXml(await host.findFiles(), url.origin), {
      headers: xmlHeaders,
    });
  } catch {
    return comeBackLater();
  }
}

/**
 * Answers GET /sitemaps/<page>.xml, one file of addresses.
 *
 * @param url - the request's address
 * @param page - the file's number
 * @param host - how to read the file
 * @returns the file; 404 past the end or on a preview copy; 503 when the database can't be reached
 */
async function answerFile(url: URL, page: number, host: SitemapHost): Promise<Response> {
  if (isPreviewHost(url.hostname)) return new Response('', { status: 404 });
  let entries: SitemapEntry[];
  let openLanguages: readonly AppPageLanguage[];
  try {
    [entries, openLanguages] = await Promise.all([host.findFile(page), openLanguagesFrom(host)]);
  } catch {
    return comeBackLater();
  }
  if (entries.length === 0) return new Response('', { status: 404 });
  return new Response(sitemapXml(entries, url.origin, openLanguages), { headers: xmlHeaders });
}

/**
 * Answers GET /sitemap.xml, GET /sitemaps/<page>.xml or GET /robots.txt.
 *
 * @param request - the incoming GET request
 * @param host - how to read the sitemap from the database
 * @returns the file; 503 when the database can't be reached, so crawlers come back later instead
 *   of reading an empty list; null for any other address
 */
export async function handleSitemapFiles(
  request: Request,
  host: SitemapHost,
): Promise<Response | null> {
  const url = new URL(request.url);
  if (url.pathname === '/robots.txt') return answerRobots(url, host);
  if (url.pathname === '/sitemap.xml') return answerIndex(url, host);
  const page = sitemapPageFrom(url.pathname);
  if (page !== null) return answerFile(url, page, host);
  return null;
}
