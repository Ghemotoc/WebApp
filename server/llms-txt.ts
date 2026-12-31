/**
 * /llms.txt: a short plain-text map of the site for AI assistants and AI search (bundle GEO-1;
 * Robert, 15 Dec 2026, 06:24 UTC, "SEO · Check and fix GEO and AI search": "the main story pages
 * are accessible to all, so yes + all classics are available to AI tools, robots, all").
 *
 * Why it exists: AI tools answer questions such as "where can I post a story one chapter at a
 * time?" from what they can read quickly. Before GEO-1 /llms.txt answered the app's empty page,
 * so an AI tool learnt nothing about the platform from it. The llmstxt.org proposal is a Markdown
 * file at the site's root: the site's name, a one-line summary, a few facts, then lists of links
 * with a line each. The same idea runs on the consultancy's site (engage-grow-hub,
 * scripts/lib/llmsTxt.mjs): definition first, facts, then every page with its plain summary.
 * What it writes, in English (AI tools read English best, and the website's x-default place is
 * Romania's English page, decided 17 Oct 2026, 19:16):
 * - the site's name (from index.html: names are settings) and the home page's description, as staff
 *   wrote it in the CMS (website page text comes only from the CMS, CLAUDE.md rule 4);
 * - facts about the platform and how AI tools may use it (interface text, src/locales/en/llms.json);
 * - the main pages, the landing pages (llms_landing_slugs(), then landing_page() for each), the
 *   writing guides and help pages (website_content()) and the home page's questions with answers.
 * Only live, public pages that search engines may list; a page staff hid from search is left out.
 * Who calls it: functions/llms.txt.ts on Cloudflare Pages, and server/pages-functions-plugin.ts
 * locally.
 * What it calls: the Supabase REST endpoints /rest/v1/rpc/website_content, llms_landing_slugs,
 * landing_page, landing_classics_count and story_language_choices with the public anon key.
 * Never logged: the request, the visitor or any page text (CLAUDE.md rule 12).
 */
import englishWords from '../src/locales/en/llms.json';
import {
  landingPageWords,
  plainWordsOf,
  shortenedAtWord,
  textOf,
  websitePageWords,
  withSearchFields,
} from '../src/lib/searchWords';
import { languageNamesIn } from '../src/lib/language-names';
import { isRestingLandingPage } from '../src/lib/restingPages';
import { wholeNumberWords } from '../src/lib/whole-number';
import { fallbackPlace, pathAtPlace } from '../src/lib/websitePlace';
import { interfaceLanguages, type InterfaceLanguage } from '../src/schemas/interfaceLanguages';
import type { DatabaseSettings } from './link-preview.ts';
import { readForCrawlerFile } from './page-read.ts';

/** The longest line under a link: enough for a summary, short enough to scan. */
const LINE_LONGEST = 200;

/** One row of website_content() as the REST endpoint answers it (only the parts read here). */
export interface LlmsContentRow {
  entry_key: string;
  content: Record<string, unknown>;
}

/** One link in a list: its text, its address and the line after it (may be empty). */
export interface LlmsLink {
  title: string;
  path: string;
  line: string;
}

/** Everything the file is written from, read by readLlmsInput(). */
export interface LlmsInput {
  /** The site's name from index.html. */
  siteName: string;
  /** The home page's description (staff's search description, else its introduction). */
  summary: string;
  /** How many classics are free to read, or null when it couldn't be read. */
  classicsCount: number | null;
  /** The interface languages that are open, in the menus' order. */
  openLanguages: InterfaceLanguage[];
  /** The landing pages, guides and help pages, each list in its order. */
  landingPages: LlmsLink[];
  guides: LlmsLink[];
  helpPages: LlmsLink[];
  /** The home page's questions with their answers' plain words. */
  questions: { question: string; answer: string }[];
}

/** What the handler needs from its host (Cloudflare or the local plugin). */
export interface LlmsHost {
  /** The app's index.html, for the site's name. */
  fetchIndexHtml: () => Promise<Response>;
  /** Calls one public database function with the anon key and answers its JSON. */
  callFunction: (name: string, body: Record<string, unknown>) => Promise<unknown>;
}

/**
 * CMS text with its tokens filled in: "{{productName}}" becomes the site's name and
 * "{{classicsCount}}" the number of classics (LANDING-FIX-1a); any other token, or the count when
 * it couldn't be read, is left out with the space after it, so the file never shows a raw token.
 *
 * @param text - the stored words
 * @param input - the site's name and the classics' number
 * @returns the words
 */
export function withTokensFilled(
  text: string,
  input: Pick<LlmsInput, 'siteName' | 'classicsCount'>,
): string {
  let filled = text.replaceAll('{{productName}}', input.siteName);
  if (input.classicsCount !== null) {
    filled = filled.replaceAll('{{classicsCount}}', wholeNumberWords(input.classicsCount, 'en'));
  }
  return filled.replace(/\{\{\w+\}\}\s?/g, '').trim();
}

/**
 * Writes one Markdown link line: "- [Title](https://…/path): line".
 *
 * @param link - the link
 * @param origin - the site's origin
 * @returns the line; without ": …" when the link has no line
 */
function linkLine(link: LlmsLink, origin: string): string {
  // Square brackets in a title would end the link text early, so they become round ones.
  const title = link.title.replaceAll('[', '(').replaceAll(']', ')');
  const line = shortenedAtWord(link.line, LINE_LONGEST);
  return `- [${title}](${origin}${link.path})${line === '' ? '' : `: ${line}`}`;
}

/**
 * Writes a section: its heading and its lines, or nothing when it has no lines.
 *
 * @param heading - the section's heading
 * @param lines - its lines
 * @returns the section's lines with a blank line after, or none
 */
function section(heading: string, lines: string[]): string[] {
  if (lines.length === 0) return [];
  return [`## ${heading}`, '', ...lines, ''];
}

/**
 * The facts under the summary, from the locale file; the classics line only with its number.
 *
 * @param input - the number of free classics (or null) and the open languages
 * @returns the fact lines
 */
function factLines({
  classicsCount,
  openLanguages,
}: Pick<LlmsInput, 'classicsCount' | 'openLanguages'>): string[] {
  const facts = englishWords.facts;
  const lines = [facts.chapters];
  // The number reads like the landing pages' "4,475" (English number format).
  if (classicsCount !== null && classicsCount > 0) {
    const count = wholeNumberWords(classicsCount, 'en');
    lines.push(facts.classics.replace('{{count}}', count));
  }
  const languages = languageNamesIn(openLanguages, 'en');
  lines.push(facts.community, facts.ratings, facts.languages.replace('{{languages}}', languages));
  return lines.map((line) => `- ${line}`);
}

/**
 * The main pages: the home page, Discover, the forums, the guides, the help centre and Contact, at
 * the website's x-default place where they have one (Romania's English page).
 *
 * @param summary - the home page's description
 * @returns the links
 */
function mainPages(summary: string): LlmsLink[] {
  const pages = englishWords.pages;
  return [
    { title: pages.home, path: pathAtPlace(fallbackPlace, '/'), line: summary },
    { title: pages.discover, path: '/discover', line: pages.discoverLine },
    { title: pages.forums, path: '/forums', line: pages.forumsLine },
    { title: pages.guides, path: pathAtPlace(fallbackPlace, '/guides'), line: pages.guidesLine },
    { title: pages.help, path: pathAtPlace(fallbackPlace, '/help'), line: pages.helpLine },
    { title: pages.contact, path: '/contact', line: pages.contactLine },
  ];
}

/**
 * Writes the whole file.
 *
 * @param input - what it is written from
 * @param origin - the site's origin, for example "https://example.com"
 * @returns the Markdown text, ending in one newline
 */
export function buildLlmsTxt(input: LlmsInput, origin: string): string {
  const sections = englishWords.sections;
  const aiUse = englishWords.aiUse;
  const filled = (text: string) => withTokensFilled(text, input);
  const ownSummary = filled(input.summary);
  const summary = ownSummary === '' ? englishWords.summaryFallback : ownSummary;
  // Step 1: the name, the summary as a quote (llmstxt.org) and the facts.
  const lines = [`# ${input.siteName}`, '', `> ${summary}`, '', ...factLines(input), ''];
  // Step 2: the lists of links, each left out when empty; CMS words get their tokens filled in.
  const toLines = (links: LlmsLink[]) =>
    links.map((link) =>
      linkLine({ ...link, title: filled(link.title), line: filled(link.line) }, origin),
    );
  lines.push(...section(sections.pages, toLines(mainPages(summary))));
  lines.push(...section(sections.about, toLines(input.landingPages)));
  lines.push(...section(sections.guides, toLines(input.guides)));
  lines.push(...section(sections.help, toLines(input.helpPages)));
  // Step 3: the questions, each a heading with its answer under it, as the home page shows them.
  const questionLines = input.questions.flatMap((item) => [
    `### ${filled(item.question)}`,
    '',
    filled(item.answer),
    '',
  ]);
  lines.push(...section(sections.questions, questionLines).slice(0, -1));
  // Step 4: how AI tools may use the site (GEO-1; the Terms' no-AI-training promise, LEGAL-1).
  lines.push(
    ...section(
      sections.aiUse,
      [aiUse.open, aiUse.chapters, aiUse.classics].map((line) => `- ${line}`),
    ),
  );
  return `${lines.join('\n').replace(/\n+$/, '')}\n`;
}

/**
 * The live help pages a visitor can read, as links at the x-default place.
 *
 * @param rows - website_content('help_page') rows
 * @returns the links, without the ones staff hid from search engines
 */
export function helpLinksOf(rows: LlmsContentRow[]): LlmsLink[] {
  return rows
    .map((row) => ({ row, words: websitePageWords('help_page', row.content) }))
    .filter(({ words }) => !words.isHidden && words.title !== '')
    .map(({ row, words }) => ({
      title: words.title,
      path: pathAtPlace(fallbackPlace, `/help/${row.entry_key}`),
      line: words.description,
    }));
}

/**
 * The live writing guides, as links under their area at the x-default place.
 *
 * @param rows - website_content('guide') rows
 * @returns the links, without the ones staff hid or that have no area
 */
export function guideLinksOf(rows: LlmsContentRow[]): LlmsLink[] {
  return rows
    .map((row) => {
      const words = withSearchFields(row.content.search, {
        title: textOf(row.content.title),
        description: textOf(row.content.summary),
      });
      return { row, words, area: textOf(row.content.area) };
    })
    .filter(({ words, area }) => !words.isHidden && words.title !== '' && area !== '')
    .map(({ row, words, area }) => ({
      title: words.title,
      path: pathAtPlace(fallbackPlace, `/guides/${area}/${row.entry_key}`),
      line: words.description,
    }));
}

/**
 * The home page's questions with their answers' plain words, in staff's order, as the home page
 * shows them (not the ones kept for the help centre only).
 *
 * @param rows - website_content('question') rows
 * @returns the questions
 */
export function questionsOf(rows: LlmsContentRow[]): LlmsInput['questions'] {
  const position = (row: LlmsContentRow) => {
    const value = row.content.position;
    return typeof value === 'number' ? value : Number.MAX_SAFE_INTEGER;
  };
  return rows
    .filter((row) => row.content.showOn !== 'help')
    .sort((first, second) => position(first) - position(second))
    .map((row) => ({
      question: textOf(row.content.question),
      answer: plainWordsOf(textOf(row.content.answer)),
    }))
    .filter((item) => item.question !== '' && item.answer !== '');
}

/**
 * Reads one kind of live website content in English at the x-default place.
 *
 * @param host - how to call the database
 * @param kind - "home_page", "help_page", "guide" or "question"
 * @returns the rows; none when the database can't answer (the file then goes out without them)
 */
async function liveRows(host: LlmsHost, kind: string): Promise<LlmsContentRow[]> {
  try {
    const rows = await host.callFunction('website_content', {
      wanted_kind: kind,
      visitor_country: fallbackPlace.country.toUpperCase(),
      wanted_language: fallbackPlace.language,
    });
    return Array.isArray(rows) ? (rows as LlmsContentRow[]) : [];
  } catch {
    console.warn(`llms.txt: the ${kind} content could not be read; it went out without it.`);
    return [];
  }
}

/**
 * Reads the landing pages: their addresses, then each page's English words.
 *
 * @param host - how to call the database
 * @returns the links; none when the database can't answer
 */
async function landingLinks(host: LlmsHost): Promise<LlmsLink[]> {
  try {
    const slugs = await host.callFunction('llms_landing_slugs', {});
    if (!Array.isArray(slugs)) return [];
    // A page that rests leads to the home page, so it isn't listed (S1-E20-19).
    const listed = slugs.filter((slug: unknown) => !isRestingLandingPage(String(slug)));
    const pages = await Promise.all(
      listed.map(async (slug: unknown) => {
        const page = (await host.callFunction('landing_page', { page_slug: slug })) as {
          content?: Record<string, unknown>;
        } | null;
        const words = landingPageWords(page?.content ?? {}, 'en');
        if (words.title === '' || words.isHidden) return null;
        return {
          title: words.title,
          path: pathAtPlace(fallbackPlace, `/c/${String(slug)}`),
          line: words.description,
        };
      }),
    );
    return pages.filter((link): link is LlmsLink => link !== null);
  } catch {
    console.warn('llms.txt: the landing pages could not be read; it went out without them.');
    return [];
  }
}

/**
 * Reads how many classics are free to read (the number the landing pages show).
 *
 * @param host - how to call the database
 * @returns the number, or null when it can't be read
 */
async function classicsCount(host: LlmsHost): Promise<number | null> {
  try {
    const count = await host.callFunction('landing_classics_count', {});
    return typeof count === 'number' ? count : null;
  } catch {
    return null;
  }
}

/**
 * Reads which interface languages are open (S1-E18-01).
 *
 * @param host - how to call the database
 * @returns the open ones, in the menus' order; the two that are always open when it can't be read
 */
async function openLanguages(host: LlmsHost): Promise<InterfaceLanguage[]> {
  try {
    const rows = await host.callFunction('story_language_choices', {});
    if (!Array.isArray(rows)) return ['en', 'ro'];
    const open = new Set(
      (rows as { code: string; is_open: boolean }[])
        .filter((row) => row.is_open)
        .map((row) => row.code),
    );
    const languages = interfaceLanguages.filter((code) => open.has(code));
    return languages.length > 0 ? languages : ['en', 'ro'];
  } catch {
    return ['en', 'ro'];
  }
}

/**
 * Reads everything the file is written from, at once.
 *
 * @param host - how to read index.html and call the database
 * @returns the input
 * Errors: throws only when index.html can't be read (the site's name is needed).
 */
export async function readLlmsInput(host: LlmsHost): Promise<LlmsInput> {
  const [page, home, help, guides, questions, landing, count, languages] = await Promise.all([
    host.fetchIndexHtml().then((response) => response.text()),
    liveRows(host, 'home_page'),
    liveRows(host, 'help_page'),
    liveRows(host, 'guide'),
    liveRows(host, 'question'),
    landingLinks(host),
    classicsCount(host),
    openLanguages(host),
  ]);
  const homeRow = home.find((row) => row.entry_key === 'home');
  const summary =
    homeRow === undefined ? '' : websitePageWords('home_page', homeRow.content).description;
  return {
    siteName: /<title>([^<]*)<\/title>/.exec(page)?.[1]?.trim() ?? '',
    summary,
    classicsCount: count,
    openLanguages: languages,
    landingPages: landing,
    guides: guideLinksOf(guides),
    helpPages: helpLinksOf(help),
    questions: questionsOf(questions),
  };
}

/**
 * The host for Cloudflare and local development: index.html from the given reader and the
 * database through Supabase's REST endpoint with the public anon key.
 *
 * @param settings - the Supabase address and public anon key
 * @param fetchIndexHtml - how to read index.html
 * @returns the host
 */
export function databaseLlmsHost(
  settings: DatabaseSettings,
  fetchIndexHtml: () => Promise<Response>,
): LlmsHost {
  return {
    fetchIndexHtml,
    callFunction: async (name, body) => {
      const response = await readForCrawlerFile(`${settings.supabaseUrl}/rest/v1/rpc/${name}`, {
        method: 'POST',
        headers: {
          apikey: settings.anonKey,
          Authorization: `Bearer ${settings.anonKey}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify(body),
      });
      if (!response.ok) throw new Error(`${name} answered ${response.status}`);
      return response.json();
    },
  };
}

/**
 * Answers GET /llms.txt.
 *
 * @param request - the incoming request
 * @param host - how to read index.html and the database
 * @returns the file as plain UTF-8 text, kept by caches for a day (it changes when staff publish)
 */
export async function handleLlmsTxt(request: Request, host: LlmsHost): Promise<Response> {
  const origin = new URL(request.url).origin;
  const input = await readLlmsInput(host);
  return new Response(buildLlmsTxt(input, origin), {
    headers: {
      'Content-Type': 'text/plain; charset=utf-8',
      'Cache-Control': 'public, max-age=86400',
    },
  });
}
