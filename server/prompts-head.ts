/**
 * The head and first words of the library of writing prompts: "/prompts", a kind
 * ("/prompts/poems"), a topic ("/prompts/poems/nature") and one prompt
 * ("/prompts/the-quiet-dragon-2"), in every open language (S1-E11-129).
 *
 * It writes into the app's index.html, before any script runs:
 * - the title and description, the same words the screens use (src/lib/promptLibrary.ts);
 * - the canonical link and the links to the page in the other languages that have its prompts. A
 *   page without its own words in a language points to the English one (SEO, 1 Jan 2027);
 * - the prompts with their words, and plain links to the kinds, the topics and the stories, for
 *   crawlers that never run JavaScript;
 * - the questions, on the main page.
 * One prompt's page asks search engines to stay away until a visitor can read a story on it. An
 * older name in its address leads to the right one. While the library is empty, /prompts is the page
 * of the weekly prompts, as /prompts/earlier always is (app-page-head.ts).
 *
 * Who calls it: functions/prompts/[[path]].ts on Cloudflare Pages, server/language-pages-function.ts
 * through it, and server/pages-functions-plugin.ts locally. What it calls: prompt_library_page(),
 * prompt_library_list() and library_prompt_page() with the public anon key, and the shared tag
 * writers. Never logged: the request or the visitor (CLAUDE.md, "People and data").
 */
import englishPrompts from '../src/locales/en/prompts.json';
import romanianPrompts from '../src/locales/ro/prompts.json';
import type { PageHeadWords } from '../src/lib/pageHeadWords.ts';
import {
  kindHeading,
  onePromptPath,
  onePromptWords,
  parsePromptsPath,
  promptListPath,
  promptListWords,
  promptsMainWords,
  promptsPath,
  promptsReadOf,
  topicsWithPrompts,
  writingKinds,
  type PromptsAddress,
  type PromptsSay,
  type TopicCounts,
  type WritingKind,
} from '../src/lib/promptLibrary.ts';
import { handleAppPage } from './app-page-head.ts';
import {
  appPageAddressOf,
  appPageAlternates,
  appPagePathIn,
  closedLanguageForward,
  openLanguagesFrom,
  type AppPageLanguage,
  type OpenLanguagesHost,
} from './app-page-language.ts';
import type { PageWithPicture } from './page-pictures.ts';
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

/** A page of the prompts and its language. */
export interface PromptsPageAddress {
  place: PromptsAddress;
  language: AppPageLanguage;
}

/** A link in the first HTML: an address without its language, and its words. */
interface PromptsLink {
  path: string;
  text: string;
}

/** What the head needs from the database's answer. */
export interface PromptsHead {
  words: PageHeadWords;
  /** The line under the heading; null for one prompt, whose whole words follow. */
  lead: string | null;
  /** The page's own address, without a language: for one prompt with its name as it is today. */
  path: string;
  /** Each prompt as "name: words". */
  prompts: string[];
  links: PromptsLink[];
  /** The languages whose page has words of its own; null when every open language does. */
  languages: readonly string[] | null;
  /** False for one prompt without a story, which search engines leave out. */
  isListed: boolean;
  /** Only the main page ends with the questions. */
  hasQuestions: boolean;
}

/** What the handler needs from its host (Cloudflare or the local plugin). */
export interface PromptsHeadHost extends OpenLanguagesHost {
  /** The app's index.html as the host would serve it. */
  fetchIndexHtml: () => Promise<Response>;
  /** The page's head, or null when the database has no prompt at the address. */
  findHead: (address: PromptsPageAddress) => Promise<PromptsHead | null>;
}

/** One prompt in the database's answer. */
interface PromptRow {
  name: string;
  words: string;
  address: string;
  writing_kind: WritingKind;
  topic: string;
}

/** The main page in the database's answer. */
interface MainRow {
  card: PromptRow;
  week: { tag_name: string | null; words: string } | null;
  kinds: Partial<Record<WritingKind, PromptRow[]>>;
  topics: TopicCounts;
}

/** A kind's or a topic's page in the database's answer. */
interface ListRow {
  prompts: PromptRow[];
  total: number;
  topics: TopicCounts;
  languages: string[];
}

/** One prompt's page in the database's answer. */
interface OnePromptRow {
  prompt: PromptRow;
  stories: { slug: string; title: string }[];
  is_worth_listing: boolean;
  languages: string[];
}

/**
 * Reads the address.
 *
 * @param pathname - the request's path
 * @returns the page and its language; null for any other address, and for the earlier prompts, whose
 *   page app-page-head.ts writes
 */
export function parsePromptsAddress(pathname: string): PromptsPageAddress | null {
  const address = appPageAddressOf(pathname);
  const place = address === null ? null : parsePromptsPath(address.path);
  if (address === null || place === null || place.page === 'earlier') return null;
  return { place, language: address.language };
}

/** True for the page of the weekly prompts, "/prompts/earlier", in any language. */
function isEarlierPrompts(pathname: string): boolean {
  const address = appPageAddressOf(pathname);
  return address !== null && parsePromptsPath(address.path)?.page === 'earlier';
}

/**
 * The library's texts in a language.
 *
 * @param language - the page's language
 * @returns prompts.json in that language, with English for a text it doesn't have
 */
function promptTextsIn(language: AppPageLanguage) {
  return pageTextsIn(language, 'prompts', { en: englishPrompts, ro: romanianPrompts });
}

/**
 * Reads the texts as src/lib/promptLibrary.ts asks for them: by a key put together from a kind and
 * a topic, with the gaps filled.
 *
 * @param language - the page's language
 * @returns the function that reads a text; a key that isn't there gives an empty text
 */
function promptsSayIn(language: AppPageLanguage): PromptsSay {
  const texts: unknown = promptTextsIn(language);
  return (key, values = {}) => {
    const found = key
      .split('.')
      .reduce<unknown>(
        (part, name) => (part as Record<string, unknown> | undefined)?.[name],
        texts,
      );
    return Object.entries(values).reduce(
      (text, [name, value]) => text.replaceAll(`{{${name}}}`, String(value)),
      typeof found === 'string' ? found : '',
    );
  };
}

/** A prompt as the first HTML says it: "The quiet dragon: A dragon moves in…". */
function promptLine({ name, words }: { name: string; words: string }): string {
  return `${name}: ${words}`;
}

/**
 * The links to a kind's topics that have prompts.
 *
 * @param say - reads a text
 * @param topics - how many prompts each topic has
 * @param kind - what people write
 * @returns the links, named by each topic's heading
 */
function topicLinks(say: PromptsSay, topics: TopicCounts, kind: WritingKind): PromptsLink[] {
  return topicsWithPrompts(topics, kind).map((topic) => ({
    path: promptListPath(kind, topic),
    text: say(`topics.${kind}.${topic}.heading`),
  }));
}

/** The head of /prompts: the prompts on the page, then the kinds and every topic. */
function headOfMain(row: MainRow, say: PromptsSay): PromptsHead {
  const kinds = writingKinds.filter((kind) => (row.kinds[kind] ?? []).length > 0);
  const week = row.week === null ? [] : [promptLine({ ...row.week, name: say('week.title') })];
  const prompts = [row.card, ...kinds.flatMap((kind) => row.kinds[kind] ?? [])].map(promptLine);
  return {
    words: promptsMainWords(say),
    lead: say('main.intro'),
    path: promptsPath,
    prompts: [...week, ...prompts],
    links: kinds.flatMap((kind) => [
      { path: promptListPath(kind), text: kindHeading(say, kind) },
      ...topicLinks(say, row.topics, kind),
    ]),
    languages: null,
    isListed: true,
    hasQuestions: true,
  };
}

/** The head of a kind's or a topic's page: its prompts, then the kind's topics. */
function headOfList(
  row: ListRow,
  say: PromptsSay,
  place: { kind: WritingKind; topic: string | null },
): PromptsHead {
  return {
    words: promptListWords(say, { ...place, total: row.total }),
    lead: say('topic.line'),
    path: promptListPath(place.kind, place.topic),
    prompts: row.prompts.map(promptLine),
    links: [
      { path: promptsPath, text: say('topic.back') },
      ...topicLinks(say, row.topics, place.kind),
    ],
    languages: row.languages,
    isListed: true,
    hasQuestions: false,
  };
}

/** The head of one prompt's page: its words, its stories, its topic and its kind. */
function headOfPrompt(row: OnePromptRow, say: PromptsSay): PromptsHead {
  const { prompt } = row;
  const { writing_kind: kind, topic } = prompt;
  return {
    words: onePromptWords(say, prompt),
    lead: null,
    path: onePromptPath(prompt.address),
    prompts: [prompt.words],
    links: [
      ...row.stories.map(({ slug, title }) => ({ path: `/s/${slug}`, text: title })),
      { path: promptListPath(kind, topic), text: say(`topics.${kind}.${topic}.heading`) },
      { path: promptListPath(kind), text: kindHeading(say, kind) },
    ],
    languages: row.languages,
    isListed: row.is_worth_listing,
    hasQuestions: false,
  };
}

/**
 * Reads what the head says.
 *
 * @param settings - the database's address and public key
 * @param address - the page and its language
 * @returns the head, or null when the database has no prompt there
 * @throws when the database can't be reached or refuses
 */
export async function fetchPromptsHead(
  settings: DatabaseSettings,
  { place, language }: PromptsPageAddress,
): Promise<PromptsHead | null> {
  // Step 1: the same question as the screen asks, so both show the same random prompt.
  const { target, body } = promptsReadOf(place, language);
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
  const answer = (await response.json()) as MainRow | ListRow | OnePromptRow | null;
  if (answer === null) return null;
  // Step 2: the words of the page that was asked for.
  const say = promptsSayIn(language);
  if (place.page === 'list') return headOfList(answer as ListRow, say, place);
  if (place.page === 'prompt') return headOfPrompt(answer as OnePromptRow, say);
  return headOfMain(answer as MainRow, say);
}

/**
 * The links to other pages of the site, in the page's language. A story has one address for every
 * language.
 *
 * @param links - the links
 * @param language - the page's language
 * @returns the HTML
 */
function linksHtml(links: PromptsLink[], language: AppPageLanguage): string {
  return links
    .map(({ path, text }) => {
      const address = path.startsWith('/s/') ? path : appPagePathIn(language, path);
      return `<li><a href="${escapeHtml(address)}">${escapeHtml(text)}</a></li>`;
    })
    .join('');
}

/**
 * The first HTML's words: the heading, the line under it, the prompts, the links and the questions.
 *
 * @param head - the page
 * @param language - the page's language
 * @param siteName - the site's name
 * @returns the HTML
 */
function promptsWordsHtml(head: PromptsHead, language: AppPageLanguage, siteName: string): string {
  const { title, how, owner, free, ai } = promptTextsIn(language).questions;
  const visible = {
    heading: head.words.heading,
    paragraphs: head.lead === null ? [] : [head.lead],
    ...(head.hasQuestions ? { questions: { heading: title, items: [how, owner, free, ai] } } : {}),
  };
  const prompts = head.prompts.map((prompt) => `<li>${escapeHtml(prompt)}</li>`).join('');
  return visibleWordsHtml(visible, siteName).replace(
    '</main>',
    () => `<ul>${prompts}</ul><ul>${linksHtml(head.links, language)}</ul></main>`,
  );
}

/** Where a page stands: its site, the open languages, and the status and headers it goes out with. */
interface PromptsPageSite {
  origin: string;
  openLanguages: readonly AppPageLanguage[];
  status: number;
  headers: Headers;
  /** Which link picture the page shows (S1-E18-65). */
  picture: PageWithPicture;
}

/**
 * Writes the page's head and words into index.html.
 *
 * @param html - the app's index.html
 * @param head - the page
 * @param language - its language
 * @param site - the site, the open languages, the status and the headers
 * @returns the answer
 */
function promptsResponse(
  html: string,
  head: PromptsHead,
  language: AppPageLanguage,
  site: PromptsPageSite,
): Response {
  const siteName = siteNameOf(html);
  // Step 1: the languages with a page of their own; any other says what the English page says.
  const { languages } = head;
  const ownLanguages = site.openLanguages.filter((open) => languages?.includes(open) ?? true);
  const hasOwnWords = ownLanguages.includes(language);
  const tags = websiteHeadTags(
    {
      title: head.words.title,
      tabTitle: head.words.title,
      description: head.words.description,
      language,
      isHidden: !head.isListed,
      homeExtras: null,
      picture: site.picture,
    },
    {
      url: `${site.origin}${appPagePathIn(hasOwnWords ? language : 'en', head.path)}`,
      siteName,
      origin: site.origin,
      alternates:
        hasOwnWords && head.isListed ? appPageAlternates(site.origin, head.path, ownLanguages) : [],
    },
  );
  if (!head.isListed) site.headers.set('X-Robots-Tag', 'noindex');
  // Step 2: the language, the title, the tags and the words.
  const titled = withMarkedTitle(withLanguage(html, language), head.words.title, siteName);
  const withWords = injectIntoRoot(
    injectIntoHead(titled, null, tags),
    promptsWordsHtml(head, language, siteName),
  );
  return new Response(withWords, { status: site.status, headers: site.headers });
}

/**
 * What an address gets when the database has no prompt there.
 *
 * @param request - the incoming request
 * @param address - the page and its language
 * @param host - how to read index.html
 * @returns the page of the weekly prompts at /prompts, a forward from an empty topic to its kind, or
 *   null for "This page isn't here"
 */
async function answerWithoutPrompts(
  request: Request,
  { place, language }: PromptsPageAddress,
  host: PromptsHeadHost,
): Promise<Response | null> {
  if (place.page === 'main') return handleAppPage(request, host);
  if (place.page !== 'list' || place.topic === null) return null;
  // Not for good: the topic's first prompt opens its page.
  const headers = { Location: appPagePathIn(language, promptListPath(place.kind)) };
  return new Response(null, { status: 302, headers });
}

/** The picture of each kind's page. A page for everything (kind "any") has the library's own. */
const listPictures: Partial<Record<WritingKind, PageWithPicture>> = {
  story: 'storyPrompts',
  poem: 'poemPrompts',
  play: 'playPrompts',
};

/**
 * Which link picture a page of the prompts shows: a kind's page and its topics the kind's, every other
 * page the library's.
 *
 * @param place - the page
 * @returns the picture's name
 */
function pictureOf(place: PromptsAddress): PageWithPicture {
  return (place.page === 'list' ? listPictures[place.kind] : undefined) ?? 'prompts';
}

/**
 * Answers once the prompts are known.
 *
 * @param found - index.html, the page's head, its address as it was asked and the request's own
 * @param site - the open languages, the status and the headers
 * @returns a forward from an older name of a prompt, or the page with its tags and words
 */
function answerWithHead(
  found: { html: string; head: PromptsHead; address: PromptsPageAddress; url: URL },
  site: Omit<PromptsPageSite, 'origin' | 'picture'>,
): Response {
  const { html, head, url } = found;
  const { place, language } = found.address;
  // An older name of a prompt leads to the right address, for good.
  if (place.page === 'prompt' && onePromptPath(place.address) !== head.path) {
    const location = `${appPagePathIn(language, head.path)}${url.search}`;
    return new Response(null, { status: 301, headers: { Location: location } });
  }
  return promptsResponse(html, head, language, {
    ...site,
    origin: url.origin,
    picture: pictureOf(place),
  });
}

/**
 * The app's page, ready to be changed.
 *
 * @param page - index.html as the host serves it
 * @returns its text and the headers the changed page goes out with
 */
async function changeablePage(page: Response): Promise<{ html: string; headers: Headers }> {
  const headers = new Headers(page.headers);
  headers.set('Content-Type', 'text/html; charset=utf-8');
  // The page's text changes, so the static file's length and version tag no longer apply.
  headers.delete('Content-Length');
  headers.delete('ETag');
  return { html: await page.text(), headers };
}

/**
 * Asks the host for the page's head.
 *
 * @param host - how to read it
 * @param address - the page and its language
 * @returns the head, null when no prompt is at the address, or "unreachable" when the database
 *   didn't answer (one line in the log, without the address)
 */
async function headOrUnreachable(
  host: PromptsHeadHost,
  address: PromptsPageAddress,
): Promise<PromptsHead | null | 'unreachable'> {
  try {
    return await host.findHead(address);
  } catch {
    console.warn(
      'Prompts head: the database could not be reached; the page went out without tags.',
    );
    return 'unreachable';
  }
}

/**
 * Answers a request for a page of the prompts.
 *
 * @param request - the incoming GET request
 * @param host - how to read index.html, the open languages and the head
 * @returns the page with its tags and words; a forward for a closed language, an empty topic or an
 *   older name of a prompt; 404 when there is no prompt at the address; unchanged when the database
 *   can't be reached
 */
export async function handlePromptsPage(
  request: Request,
  host: PromptsHeadHost,
): Promise<Response> {
  const url = new URL(request.url);
  // Step 1: the earlier prompts keep the head they always had.
  if (isEarlierPrompts(url.pathname)) return handleAppPage(request, host);
  const address = parsePromptsAddress(url.pathname);
  const [page, openLanguages] = await Promise.all([host.fetchIndexHtml(), openLanguagesFrom(host)]);
  if (!page.ok) return page;
  // A closed language's address leads to the plain one (S1-E18-02).
  const forward = closedLanguageForward(url, openLanguages);
  if (forward !== null) return forward;
  const { html, headers } = await changeablePage(page);
  // Step 2: an address no page can have ("/prompts/poems/zebras").
  if (address === null) return missingPageAnswer(html, headers);
  // Step 3: the prompts; when the database can't be reached, the page still loads, unchanged.
  const head = await headOrUnreachable(host, address);
  if (head === 'unreachable') return standInPage(html, page.status, headers);
  if (head === null) {
    return (await answerWithoutPrompts(request, address, host)) ?? missingPageAnswer(html, headers);
  }
  return answerWithHead(
    { html, head, address, url },
    { openLanguages, status: page.status, headers },
  );
}
