/**
 * The head and first words of the names for characters: "/character-names", a language
 * ("/character-names/swedish"), a letter and the later pages of a list, in every open language
 * (S1-E3-28), and the same pages for last names, "/character-last-names" (S1-E3-34).
 *
 * It writes into the app's index.html, before any script runs:
 * - the title and description, the same words the screens use (src/lib/characterNames.ts);
 * - the canonical link and the links to the page in the other open languages. A letter's page whose
 *   names have too few meanings in another language points to the English page, because the two
 *   pages would say the same (SEO, 31 Dec 2026);
 * - the names with their meanings, and plain links to the languages, the letters and the other
 *   pages, for crawlers that never run JavaScript;
 * - the questions, on the main page and a language's page.
 * An address without names answers 404, and so does every address until the names are loaded.
 *
 * Who calls it: functions/character-names/[[path]].ts and functions/character-last-names/[[path]].ts
 * on Cloudflare Pages,
 * server/language-pages-function.ts through it, and server/pages-functions-plugin.ts locally. What
 * it calls: character_names_page() and character_names_list() with the public anon key, and the
 * shared tag writers. Never logged: the request or the visitor (CLAUDE.md rule 12).
 */
import englishNames from '../src/locales/en/names.json';
import romanianNames from '../src/locales/ro/names.json';
import {
  characterNamesPath,
  letterOfSlug,
  namesLanguageWords,
  namesMainWords,
  namesReadOf,
  parseCharacterNamesPath,
  type LanguageNameWords,
  type NamesAddress,
  type NamesKind,
} from '../src/lib/characterNames.ts';
import type { PageHeadWords } from '../src/lib/pageHeadWords.ts';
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
} from './website-head.ts';

/** A names page and its language. */
export interface NamesPageAddress extends NamesAddress {
  language: AppPageLanguage;
}

/** A link in the first HTML: an address without its language, and its words. */
interface NamesLink {
  path: string;
  text: string;
}

/** What the head needs from the database's answer. */
export interface NamesHead {
  words: PageHeadWords;
  /** The names, each with its meaning when there is one. */
  names: string[];
  links: NamesLink[];
  /** False for a list with too few meanings in this language. */
  isWorthListing: boolean;
  /** The main page and a language's page end with the questions; null for a list. */
  questions: NamesQuestionFacts | null;
}

/** What decides which questions show, as on the screen (NameQuestions.tsx). */
interface NamesQuestionFacts {
  kind: NamesKind;
  hasMeanings: boolean;
  hasUncertain: boolean;
}

/** What the handler needs from its host (Cloudflare or the local plugin). */
export interface NamesHeadHost extends OpenLanguagesHost {
  /** The app's index.html as the host would serve it. */
  fetchIndexHtml: () => Promise<Response>;
  /** The page's head, or null when there are no names at the address. */
  findHead: (address: NamesPageAddress) => Promise<NamesHead | null>;
}

/** One name in the database's answer. */
interface NameRow {
  name: string;
  meaning: string | null;
}

/** A list in the database's answer. */
interface ListRow {
  language: LanguageNameWords & { slug: string };
  letters: string[];
  letter: string;
  page: number;
  pages?: { page: number; starts_with: string }[];
  names?: NameRow[];
  is_worth_listing: boolean;
  has_meanings: boolean;
}

/** The main page or a language's page in the database's answer. */
interface PageRow {
  language: (LanguageNameWords & { slug: string }) | null;
  languages: { slug: string; label: string | null }[];
  language_count: number;
  card: NameRow;
  names: NameRow[];
  list: ListRow | null;
  is_worth_listing: boolean;
  has_meanings: boolean;
  has_uncertain: boolean;
}

/**
 * Reads the address.
 *
 * @param pathname - the request's path
 * @returns the page and its language, or null for any other address
 */
export function parseNamesAddress(pathname: string): NamesPageAddress | null {
  const address = appPageAddressOf(pathname);
  const place = address === null ? null : parseCharacterNamesPath(address.path);
  return address === null || place === null ? null : { ...place, language: address.language };
}

/** A name as the first HTML says it: "Ylva: She-wolf". */
function nameLine({ name, meaning }: NameRow): string {
  return meaning === null ? name : `${name}: ${meaning}`;
}

/**
 * The links of a list: its letters, then its other pages.
 *
 * @param list - the list
 * @param kind - first or last names
 * @returns the links
 */
function listLinks(list: ListRow, kind: NamesKind): NamesLink[] {
  const { slug } = list.language;
  const letters = list.letters.map((letter) => ({
    path: characterNamesPath({ kind, languageSlug: slug, letter, page: 1 }),
    text: letterOfSlug(letter),
  }));
  const pages = (list.pages ?? [])
    .filter(({ page }) => page !== list.page)
    .map(({ page, starts_with: startsWith }) => ({
      path: characterNamesPath({ kind, languageSlug: slug, letter: list.letter, page }),
      text: startsWith,
    }));
  return [...letters, ...pages];
}

/**
 * The head of the main page or a language's page.
 *
 * @param row - the database's answer
 * @param place - first or last names, and the page's language
 * @returns the head
 */
function headOfPage(row: PageRow, { kind, language }: NamesPageAddress): NamesHead {
  const { list } = row;
  const hasMeanings = row.has_meanings;
  const firstPage = { kind, letter: '', page: 1, isWorthListing: false, hasMeanings };
  const words =
    row.language === null
      ? namesMainWords(language, { kind, languageCount: row.language_count, hasMeanings })
      : namesLanguageWords(language, row.language, firstPage);
  // A language with one list shows it here; the others show ten names and their letters.
  const names = list?.names ?? [row.card, ...row.names];
  const languages = row.languages.map(({ slug, label }) => ({
    path: characterNamesPath({ kind, languageSlug: slug, letter: '', page: 1 }),
    text: label ?? namesLanguageWords(language, {}, firstPage).heading,
  }));
  return {
    words,
    names: names.map(nameLine),
    links: list === null ? languages : listLinks(list, kind),
    isWorthListing: true,
    questions: { kind, hasMeanings, hasUncertain: row.has_uncertain },
  };
}

/**
 * The head of a letter's page or a later page of a list.
 *
 * @param row - the database's answer
 * @param place - first or last names, and the page's language
 * @returns the head
 */
function headOfList(row: ListRow, { kind, language }: NamesPageAddress): NamesHead {
  return {
    words: namesLanguageWords(language, row.language, {
      kind,
      letter: row.letter,
      page: row.page,
      isWorthListing: row.is_worth_listing,
      hasMeanings: row.has_meanings,
    }),
    names: (row.names ?? []).map(nameLine),
    links: listLinks(row, kind),
    isWorthListing: row.is_worth_listing,
    questions: null,
  };
}

/**
 * Reads what the head says.
 *
 * @param settings - the database's address and public key
 * @param address - the page and its language
 * @returns the head, or null when there are no names there
 * @throws when the database can't be reached or refuses
 */
export async function fetchNamesHead(
  settings: DatabaseSettings,
  address: NamesPageAddress,
): Promise<NamesHead | null> {
  const { target, body } = namesReadOf(address, address.language);
  const response = await readForPage(settings, `${settings.supabaseUrl}/rest/v1/${target}`, {
    method: 'POST',
    headers: {
      apikey: settings.anonKey,
      Authorization: `Bearer ${settings.anonKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(body),
  });
  if (!response.ok) throw new Error(`${target} answered ${response.status}`);
  const answer = (await response.json()) as PageRow | ListRow | null;
  if (answer === null) return null;
  return 'languages' in answer ? headOfPage(answer, address) : headOfList(answer, address);
}

/**
 * The questions in the page's order, the same ones as on the screen.
 *
 * @param language - the page's language
 * @param facts - first or last names, and whether any name has a meaning or an uncertain origin
 * @returns the heading and the questions with their answers
 */
function questionsIn(language: AppPageLanguage, facts: NamesQuestionFacts) {
  const { title, real, uncertain, ai, use, useLast, saved } = pageTextsIn(language, 'names', {
    en: englishNames,
    ro: romanianNames,
  }).questions;
  const aboutAi = {
    question: ai.question,
    answer: facts.hasMeanings ? ai.answer : ai.answerPlain,
  };
  const aboutUse = facts.kind === 'last' ? useLast : use;
  const items = [real, ...(facts.hasUncertain ? [uncertain] : []), aboutAi, aboutUse, saved];
  return { heading: title, items };
}

/**
 * The first HTML's words: the heading, the line under it, the names, the links and the questions.
 *
 * @param head - the page
 * @param language - the page's language
 * @param siteName - the site's name
 * @returns the HTML
 */
function namesWordsHtml(head: NamesHead, language: AppPageLanguage, siteName: string): string {
  const names = head.names.map((name) => `<li>${escapeHtml(name)}</li>`).join('');
  const links = head.links
    .map(
      ({ path, text }) =>
        `<li><a href="${escapeHtml(appPagePathIn(language, path))}">${escapeHtml(text)}</a></li>`,
    )
    .join('');
  const visible = {
    heading: head.words.heading,
    paragraphs: [head.words.description],
    ...(head.questions === null ? {} : { questions: questionsIn(language, head.questions) }),
  };
  const words = visibleWordsHtml(visible, siteName);
  return words.replace('</main>', () => `<ul>${names}</ul><ul>${links}</ul></main>`);
}

/** Where a page stands: its site, the open languages, and the status and headers it goes out with. */
interface NamesPageSite {
  origin: string;
  openLanguages: readonly AppPageLanguage[];
  status: number;
  headers: Headers;
}

/**
 * Writes the page's head and words into index.html.
 *
 * @param html - the app's index.html
 * @param head - the page
 * @param address - its address and language
 * @param site - the site, the open languages, the status and the headers
 * @returns the answer
 */
function namesResponse(
  html: string,
  head: NamesHead,
  address: NamesPageAddress,
  site: NamesPageSite,
): Response {
  const { language } = address;
  const siteName = siteNameOf(html);
  const path = characterNamesPath(address);
  // A list without enough meanings in this language says what the English page says.
  const canonicalLanguage = head.isWorthListing ? language : 'en';
  const tags = websiteHeadTags(
    {
      title: head.words.title,
      tabTitle: head.words.title,
      description: head.words.description,
      language,
      isHidden: false,
      homeExtras: null,
      picture: address.kind === 'first' ? 'firstNames' : 'lastNames',
    },
    {
      url: `${site.origin}${appPagePathIn(canonicalLanguage, path)}`,
      siteName,
      origin: site.origin,
      alternates: head.isWorthListing
        ? appPageAlternates(site.origin, path, site.openLanguages)
        : [],
    },
  );
  const titled = withMarkedTitle(withLanguage(html, language), head.words.title, siteName);
  const withWords = injectIntoRoot(
    injectIntoHead(titled, null, tags),
    namesWordsHtml(head, language, siteName),
  );
  return new Response(withWords, { status: site.status, headers: site.headers });
}

/**
 * Answers a request for a names page.
 *
 * @param request - the incoming GET request
 * @param host - how to read index.html, the open languages and the head
 * @returns the page with its tags and words; a forward for a closed language; 404 when there are no
 *   names at the address; unchanged when the database can't be reached
 */
export async function handleNamesPage(request: Request, host: NamesHeadHost): Promise<Response> {
  // Step 1: the page itself.
  const url = new URL(request.url);
  const address = parseNamesAddress(url.pathname);
  const [page, openLanguages] = await Promise.all([host.fetchIndexHtml(), openLanguagesFrom(host)]);
  if (!page.ok) return page;
  // A closed language's address leads to the plain one (S1-E18-02).
  const forward = closedLanguageForward(url, openLanguages);
  if (forward !== null) return forward;
  const html = await page.text();
  const headers = new Headers(page.headers);
  headers.set('Content-Type', 'text/html; charset=utf-8');
  // The page's text changes, so the static file's length and version tag no longer apply.
  headers.delete('Content-Length');
  headers.delete('ETag');
  // Step 2: an address no names page can have ("/character-names/swedish/T!").
  if (address === null) return missingPageAnswer(html, headers);
  // Step 3: the names; when the database can't be reached, the page still loads, unchanged.
  let head: NamesHead | null;
  try {
    head = await host.findHead(address);
  } catch {
    console.warn('Names head: the database could not be reached; the page went out without tags.');
    return standInPage(html, page.status, headers);
  }
  if (head === null) return missingPageAnswer(html, headers);
  // Step 4: the tags, the title and the words.
  return namesResponse(html, head, address, {
    origin: url.origin,
    openLanguages,
    status: page.status,
    headers,
  });
}
