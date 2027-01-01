/**
 * Search and share words for category, tag, genre and mood pages: "/discover/c/<slug>"
 * ("Poezie"), "/discover/t/<tag>" ("#fantezie") (bundle SEO-FIX-5), "/discover/g/<genre>"
 * ("Fantasy", bundle SEO-FIX-6; Robert, 14 Dec 2026: every genre, and any added later, gets its
 * own page, made by template from the database, no AI) and "/discover/m/<mood>" ("Sad", MOODS-3;
 * Robert, 17 Dec 2026: people search by feeling, "sad poems").
 *
 * Why it exists: Bing Webmaster Tools (14 Dec 2026) flagged titles under 50 characters and pages
 * with too few words. These pages went out as the bare app page: the product's name as the title
 * and no words before the app starts. Robert asked (14 Dec 2026, thread "SEO · Fix short titles
 * and thin homepage") for their words to be made automatically, so every new category or tag gets
 * them the moment it exists, with nobody writing them by hand.
 * What it writes, all from one template and the database:
 * - the title: the page's name, words for its kind and the site's name, about 50 to 60
 *   characters (src/lib/searchTitle.ts, SEO-FIX-4): "Poezie · De citit gratuit, capitol cu
 *   capitol · SiteName";
 * - the description: staff's line under the title when there is one (BOOKS-A06, BOOKS-A09),
 *   otherwise a sentence from src/locales/<language>/searchPages.json (listPages), with the newest titles in its language;
 * - the canonical link, to the category's slug or the tag as first written;
 * - noindex while search engines may list too few stories on it: a category with none, a tag or
 *   a genre with fewer than tag_page_story_minimum() (1 since SAVED-1) (story_list_search_head(), migration
 *   …_seo_fix_5_list_pages_in_search.sql). A thin tag page still opens for people;
 * - in the first HTML: the heading, the description and links to the newest 12 listed stories,
 *   so crawlers that never run JavaScript (Bing's, most AI crawlers) read real words and links.
 * Language (LANG-2; Robert, 17 Dec 2026: English is the default, other languages on top): the
 * plain address is the English page and "/ro/discover/…" the Romanian one, each with its own
 * words, canonical link and hreflang links to the other; every other open language has its own too,
 * its words from server/page-texts.ts (S1-E18-02; server/app-page-language.ts). The
 * English words use what people search for ("read free online", Robert, 17 Dec 2026: the
 * keyword research's words).
 * Who calls it: functions/discover/c/[slug].ts, functions/discover/t/[tag].ts,
 * functions/discover/g/[genre].ts and functions/discover/m/[mood].ts on Cloudflare
 * Pages, and server/pages-functions-plugin.ts locally.
 * What it calls: the Supabase REST endpoint /rest/v1/rpc/story_list_search_head with the public
 * anon key, and the shared tag writers in server/website-head.ts and server/link-preview.ts.
 * If the database can't be reached the page still goes out, unchanged: it always loads.
 * Never logged: the request or the visitor (CLAUDE.md rule 12).
 */
import englishSearchPages from '../src/locales/en/searchPages.json';
import englishWriting from '../src/locales/en/writing.json';
import romanianSearchPages from '../src/locales/ro/searchPages.json';
import romanianWriting from '../src/locales/ro/writing.json';
import { searchTitleExtras } from '../src/lib/searchTitleWords.ts';
import {
  categoryForm,
  genreForm,
  listSearchName,
  moodSearchName,
  type ListPageForm,
} from '../src/lib/listFormWords.ts';

export type { ListPageForm };
import {
  escapeHtml,
  injectIntoHead,
  injectIntoRoot,
  siteNameOf,
  type DatabaseSettings,
} from './link-preview.ts';
import { missingPageAnswer } from './missing-page.ts';
import { readForPage, standInPage } from './page-read.ts';
import {
  documentTitleOf,
  visibleWordsHtml,
  websiteHeadTags,
  withLanguage,
  withMarkedTitle,
  type WebsiteHead,
} from './website-head.ts';
import { listPageDataTag } from './list-page-data.ts';
import { fetchSavedSearchAnswer } from './saved-search-head.ts';
import { nameInLanguage, namesFrom, type NamesByLanguage } from '../src/lib/namesByLanguage.ts';
import { pageAddress, pageFromSearch } from '../src/lib/pageNumbers.ts';
import { titleOfListPart } from './list-part-title.ts';
import { titlesInLanguage, withFormWords, wordsNotYetSaid } from './list-summary-words.ts';
import { pageTextsIn } from './page-texts.ts';
import {
  appPageAddressOf,
  appPageAlternates,
  appPagePathIn,
  closedLanguageForward,
  openLanguagesFrom,
  type AppPageLanguage,
  type OpenLanguagesHost,
} from './app-page-language.ts';

/** The kinds of list page with a head of their own. */
export type ListPageKind = 'category' | 'tag' | 'genre' | 'mood' | 'saved';

/** A list page's address: its kind, its key as the address spells it (decoded) and language. */
export interface ListPageAddress {
  kind: ListPageKind;
  key: string;
  /** "en" at the plain address, "ro" under "/ro", "sv" under "/sv" (LANG-2). */
  language: AppPageLanguage;
}

/** One story the first HTML links to. */
export interface ListPageStory {
  title: string;
  slug: string;
  /** The language it is written in (S1-E18-53); missing when the database didn't say. */
  languageCode?: string;
}

/** What the database says a list page may show. */
export interface ListPageHead {
  kind: ListPageKind;
  /** The category's slug, or the tag as first written: the page's canonical key. */
  key: string;
  /**
   * The tag as written, or the genre's or mood's name in the page's language; null for a
   * category.
   */
  name: string | null;
  /** The page's language (LANG-2). */
  language: AppPageLanguage;
  /**
   * The form the page's stories take, for the words people search with ("Romance: stories and
   * novels", SEARCHWORDS-1): from the category, or the genre's group; "any" for a tag or when
   * unknown.
   */
  form: ListPageForm;
  /** How many stories on it search engines may list. */
  storyCount: number;
  /** Staff's line under the title, or null. */
  line: string | null;
  /** True when the page may be listed (enough listed stories). */
  isListed: boolean;
  /** The newest listed stories, at most 12. */
  stories: ListPageStory[];
  /**
   * SAVED-1: a saved-search page's name for search results ("Sad poems and verse"); its name is
   * the heading the screen shows ("Poetry · Sad").
   */
  searchName?: string;
}

/** What the handler needs from its host (Cloudflare or the local plugin). */
export interface ListPageHeadHost extends OpenLanguagesHost {
  /** The app's index.html as the host would serve it. */
  fetchIndexHtml: () => Promise<Response>;
  /** The head for a list, or null when there is no such category or tag. */
  findHead: (address: ListPageAddress) => Promise<ListPageHead | null>;
}

/** The longest description search results show in full (about 155 characters). */
const DESCRIPTION_LIMIT = 155;

/** A category slug as the database keeps them: lower-case letters, digits and "_". */
const categorySlugPattern = /^[a-z0-9_]{1,60}$/;

/** A genre slug as the genres table keeps them (genres_slug_is_a_key). */
const genreSlugPattern = /^[a-z_]{2,40}$/;

/** A mood slug as the moods table keeps them (moods_slug_is_a_key, MOODS-1). */
const moodSlugPattern = /^[a-z_]{2,40}$/;

/** A tag as an address may carry it: 1 to 40 characters with no slash, quote or angle bracket. */
const tagPattern = /^[^/<>"]{1,40}$/u;

/**
 * A saved search's address after "/discover/" (SAVED-1): two or three slugs, the first not one of
 * the letters or words that already name a page ("all", "c", "g", "m", "t"); the database decides
 * whether the filters exist (saved_search_head()).
 */
const savedSearchPattern = /^(?!(?:all|c|g|m|t)\/)[a-z0-9_]{2,60}(?:\/[a-z0-9_]{2,60}){1,2}$/;

/** Each list page's letter in the address, its kind and the keys it may carry. */
const listPageKinds: Record<string, { kind: ListPageKind; keyPattern: RegExp }> = {
  c: { kind: 'category', keyPattern: categorySlugPattern },
  t: { kind: 'tag', keyPattern: tagPattern },
  g: { kind: 'genre', keyPattern: genreSlugPattern },
  // MOODS-3: a mood page.
  m: { kind: 'mood', keyPattern: moodSlugPattern },
};

/**
 * Reads a category, tag, genre or mood address from a path.
 *
 * @param pathname - the request's path, for example "/discover/c/poetry",
 *   "/discover/t/set%20in%20Romania", "/discover/g/fantasy", "/discover/m/sad" or
 *   "/ro/discover/g/fantasy"
 * @returns the kind, the key (a tag decoded, "set in Romania") and the language, or null for any
 *   other path
 */
export function parseListPageAddress(pathname: string): ListPageAddress | null {
  // Step 0: the language in front, if any (LANG-2).
  const address = appPageAddressOf(pathname);
  if (address === null) return null;
  const match = /^\/discover\/([ctgm])\/([^/]+)\/?$/.exec(address.path);
  const page = listPageKinds[match?.[1] ?? ''];
  if (match === null || page === undefined) return parseSavedSearchAddress(address);
  // Step 1: the key as written in the address, decoded ("%20" is a space).
  let key: string;
  try {
    key = decodeURIComponent(match[2] ?? '').trim();
  } catch {
    return null;
  }
  // Step 2: only keys that could name such a list; the database decides whether one does.
  if (!page.keyPattern.test(key)) return null;
  return { kind: page.kind, key, language: address.language };
}

/**
 * Reads a saved-search address (SAVED-1): "/discover/poetry/sad", "/ro/discover/romance/sad".
 *
 * @param address - the path in no language and the page's language
 * @returns the saved search's address, or null for any other path
 */
function parseSavedSearchAddress(address: {
  path: string;
  language: AppPageLanguage;
}): ListPageAddress | null {
  const key = address.path.replace(/^\/discover\//, '').replace(/\/$/, '');
  if (!address.path.startsWith('/discover/') || !savedSearchPattern.test(key)) return null;
  return { kind: 'saved', key, language: address.language };
}

/** The shape story_list_search_head() answers with. */
interface ListHeadRow {
  kind?: string;
  key?: string;
  name?: string | null;
  story_count?: number;
  line?: string | null;
  is_listed?: boolean;
  stories?: { title?: string; slug?: string; language_code?: string }[];
}

/**
 * Asks the database what a category or tag page may say.
 *
 * @param settings - the Supabase address and public anon key
 * @param address - the page's kind and key
 * @returns the head, or null when there is no such category or tag
 * Errors: throws when the database answers with an error or can't be reached.
 */
export async function fetchListPageHead(
  settings: DatabaseSettings,
  address: ListPageAddress,
): Promise<ListPageHead | null> {
  // SAVED-1: a saved search has its own function and answer.
  if (address.kind === 'saved') return fetchSavedSearchHead(settings, address);
  // Step 1: the public read, as a visitor (the anon key).
  const response = await readForPage(
    settings,
    `${settings.supabaseUrl}/rest/v1/rpc/story_list_search_head`,
    {
      method: 'POST',
      headers: {
        apikey: settings.anonKey,
        Authorization: `Bearer ${settings.anonKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ list_kind: address.kind, list_key: address.key }),
    },
  );
  if (!response.ok) throw new Error(`story_list_search_head answered ${response.status}`);
  // Step 2: no such list has no head.
  const row = (await response.json()) as ListHeadRow | null;
  if (row === null || typeof row.key !== 'string' || row.key === '') return null;
  const head = listPageHeadFrom(row, address);
  // Step 3: a genre page takes its group's form words and the genre's name in the page's
  // language (the function answers the Romanian one).
  if (address.kind === 'genre') await addGenreDetails(settings, head);
  // MOODS-3: a mood page takes the mood's name in its language.
  if (address.kind === 'mood' && head.language !== 'ro') {
    const mood = await fetchLabelRow(settings, 'moods', head.key);
    head.name = nameOfLabel(mood, head.language) ?? head.name;
  }
  return head;
}

/**
 * A saved-search page's head (SAVED-1), in the shape every list page has.
 *
 * @param settings - the Supabase address and public anon key
 * @param address - the page's key and language
 * @returns the head, or null when the address is no saved search
 * Errors: throws when the database answers with an error or can't be reached.
 */
async function fetchSavedSearchHead(
  settings: DatabaseSettings,
  address: ListPageAddress,
): Promise<ListPageHead | null> {
  const answer = await fetchSavedSearchAnswer(settings, address.key, address.language);
  if (answer === null) return null;
  return {
    kind: 'saved',
    key: answer.key,
    name: answer.heading,
    language: address.language,
    form: answer.form,
    storyCount: answer.storyCount,
    line: null,
    isListed: answer.isListed,
    stories: answer.stories,
    searchName: answer.searchName,
  };
}

/** One genre or mood, as the public tables answer it. */
interface LabelRow {
  name_en?: unknown;
  name_ro?: unknown;
  /** The names in the other languages, by code (S1-E18-16). */
  names?: unknown;
  /** The genre's group; a mood has none. */
  group_key?: unknown;
}

/**
 * Reads one genre or mood from its public table.
 *
 * @param settings - the Supabase address and public anon key
 * @param table - "genres" or "moods"
 * @param slug - its slug
 * @returns the row, or null when it can't be read (the Romanian name and the general form words
 *   then stand)
 * Errors: none for an answer with an error; throws when the database can't be reached.
 */
async function fetchLabelRow(
  settings: DatabaseSettings,
  table: 'genres' | 'moods',
  slug: string,
): Promise<LabelRow | null> {
  const columns = table === 'genres' ? 'name_en,name_ro,names,group_key' : 'name_en,name_ro,names';
  const query = `slug=eq.${encodeURIComponent(slug)}&select=${columns}`;
  const response = await readForPage(
    settings,
    `${settings.supabaseUrl}/rest/v1/${table}?${query}`,
    {
      headers: { apikey: settings.anonKey, Authorization: `Bearer ${settings.anonKey}` },
    },
  );
  if (!response.ok) return null;
  const rows = (await response.json()) as LabelRow[];
  return rows[0] ?? null;
}

/**
 * A genre's or mood's name in the page's language.
 *
 * @param row - its row, or null
 * @param language - the page's language
 * @returns the name, the English one when the language has none yet; null when there is no name
 */
function nameOfLabel(row: LabelRow | null, language: AppPageLanguage): string | null {
  if (row === null || typeof row.name_en !== 'string' || row.name_en === '') return null;
  const names: NamesByLanguage = {
    ...namesFrom(row.names),
    en: row.name_en,
    ro: typeof row.name_ro === 'string' ? row.name_ro : row.name_en,
  };
  return nameInLanguage(names, language);
}

/**
 * Gives a genre page its group's form and the genre's name in the page's language.
 *
 * @param settings - the Supabase address and public anon key
 * @param head - the genre page's head, changed in place
 */
async function addGenreDetails(settings: DatabaseSettings, head: ListPageHead): Promise<void> {
  const genre = await fetchLabelRow(settings, 'genres', head.key);
  head.form = genreForm(typeof genre?.group_key === 'string' ? genre.group_key : null);
  // The Romanian name came with the page's own answer.
  if (head.language !== 'ro') head.name = nameOfLabel(genre, head.language) ?? head.name;
}

/**
 * The locale words a list page is written in.
 *
 * @param language - the page's language
 * @returns the search page sentences and the category names
 */
function listWordsIn(language: AppPageLanguage) {
  return {
    searchPages: pageTextsIn(language, 'searchPages', {
      en: englishSearchPages,
      ro: romanianSearchPages,
    }),
    writing: pageTextsIn(language, 'writing', { en: englishWriting, ro: romanianWriting }),
  };
}

/**
 * Turns the database's answer into a head, keeping only well-formed stories.
 *
 * @param row - the answer
 * @param address - the page's kind and language
 * @returns the head
 */
function listPageHeadFrom(row: ListHeadRow, address: ListPageAddress): ListPageHead {
  const { kind, language } = address;
  const stories = (row.stories ?? []).flatMap((story) =>
    typeof story.title === 'string' && typeof story.slug === 'string'
      ? [{ title: story.title, slug: story.slug, languageCode: story.language_code }]
      : [],
  );
  return {
    kind,
    key: row.key ?? '',
    name: typeof row.name === 'string' ? row.name : null,
    language,
    // A category names its form; a genre's comes from its group (fetchListPageHead); a tag mixes.
    form: kind === 'category' ? categoryForm(row.key ?? '') : 'any',
    storyCount: typeof row.story_count === 'number' ? row.story_count : 0,
    line: typeof row.line === 'string' && row.line.trim() !== '' ? row.line.trim() : null,
    isListed: row.is_listed === true,
    stories,
  };
}

/**
 * The page's name as its screen shows it: the category's name in the page's language from the
 * writing locale file (its slug, spaced, for a category added before its name was), or "#" and the tag.
 *
 * @param head - the list's head
 * @returns the name
 */
export function listPageName(head: ListPageHead): string {
  if (head.kind === 'tag') return `#${head.name ?? head.key}`;
  // SAVED-1: a saved search's heading comes ready ("Poetry · Sad").
  if (head.kind === 'saved') return head.name ?? head.key;
  // SEO-FIX-6: a genre's name comes from the database, so a new genre needs no code change; a
  // mood's too (MOODS-3).
  if (head.kind === 'genre' || head.kind === 'mood')
    return head.name ?? head.key.replaceAll('_', ' ');
  const names: Record<string, string> = listWordsIn(head.language).writing.categories;
  return names[head.key] ?? head.key.replaceAll('_', ' ');
}

/**
 * The page's name for search results: a category or genre adds its form's short search words
 * ("Romance: stories and novels", "Poezie: poezii și versuri"; SEARCHWORDS-1), so a search for
 * "romance novels" or "sad poems" finds the words on the page. The visible heading stays the
 * name alone, as the screen shows it.
 *
 * @param head - the list's head
 * @returns the name for the title and share title
 */
export function listPageSearchName(head: ListPageHead): string {
  if (head.kind === 'tag') return listPageName(head);
  // SAVED-1: "Sad poems and verse", the words people type.
  if (head.kind === 'saved') return head.searchName ?? listPageName(head);
  // MOODS-3: "Sad: stories and poems", whatever form the stories take.
  if (head.kind === 'mood') return moodSearchName(listPageName(head), head.language);
  // S1-E5-36: Sonnets, Fables and Haiku say "examples", as the screen's title does.
  const genreSlug = head.kind === 'genre' ? head.key : null;
  return listSearchName({ name: listPageName(head), form: head.form, genreSlug }, head.language);
}

/**
 * The words people search with for the page (SEARCHWORDS-2): a genre or a mood with words of its
 * own ("romance novels, love stories…", "sad stories, sad poems…"; MOODS-3) takes them, any other
 * page its form's words ("stories, short stories, novellas, novels and books").
 *
 * @param head - the list's head
 * @param words - the listPages words in the page's language
 * @returns the words that fill {{forms}} in the description's sentence
 */
function formWordsOf(
  head: ListPageHead,
  words: ReturnType<typeof listWordsIn>['searchPages']['listPages'],
): string {
  const genreWords: Record<string, string | undefined> = words.genreWords;
  const moodWords: Record<string, string | undefined> = words.moodWords;
  const ownWords = head.kind === 'genre' ? genreWords[head.key] : undefined;
  const moodOwnWords = head.kind === 'mood' ? moodWords[head.key] : undefined;
  return ownWords ?? moodOwnWords ?? words.formWords[head.form];
}

/**
 * The name the description's sentence starts with: the tag as written, a saved search's search
 * name ("Sad poems and verse", SAVED-1), or the page's name.
 *
 * @param head - the list's head
 * @returns the name
 */
function descriptionNameOf(head: ListPageHead): string {
  if (head.kind === 'tag') return head.name ?? head.key;
  if (head.kind === 'saved') return listPageSearchName(head);
  return listPageName(head);
}

/**
 * The description: staff's line when there is one, otherwise the template sentence, with as many
 * of the newest titles as fit in about 155 characters.
 *
 * @param head - the list's head
 * @param siteName - the site's name
 * @returns the description
 */
export function listPageDescription(head: ListPageHead, siteName: string): string {
  if (head.line !== null) return head.line;
  // Step 1: the sentence for the page's kind, with its name and the site's name.
  const words = listWordsIn(head.language).searchPages.listPages;
  const name = descriptionNameOf(head);
  // SEO-FIX-6: genres take their own sentence ("Fantasy: povești de citit gratuit…").
  // SEARCHWORDS-1: every word people search with for the page's form ("stories, novellas and
  // novels"), whatever length its stories reach (Robert, 17 Dec 2026: no word count rule).
  // S1-E18-53: without the words that the name already says.
  const line = { name, language: head.language, and: words.wordBeforeLast };
  const formWords = wordsNotYetSaid(formWordsOf(head, words), line);
  const sentence = withFormWords(words[head.kind], formWords, head.language)
    .replaceAll('{{name}}', name)
    .replaceAll('{{productName}}', siteName);
  // Step 2: the newest titles in the page's language, one at a time while the whole still fits.
  let titles: string[] = [];
  for (const title of titlesInLanguage(head.stories, head.language)) {
    const tried = [...titles, title];
    const longer = `${sentence} ${words.newest.replace('{{titles}}', tried.join(', '))}`;
    if (longer.length > DESCRIPTION_LIMIT) break;
    titles = tried;
  }
  if (titles.length === 0) return sentence;
  return `${sentence} ${words.newest.replace('{{titles}}', titles.join(', '))}`;
}

/**
 * The website head for a list page: titles, description, language and visible words.
 *
 * @param head - the list's head
 * @param siteName - the site's name
 * @returns the head the shared tag writers take
 */
export function listWebsiteHead(head: ListPageHead, siteName: string): WebsiteHead {
  const name = listPageName(head);
  const description = listPageDescription(head, siteName);
  const searchName = listPageSearchName(head);
  return {
    title: searchName,
    tabTitle: searchName,
    description,
    language: head.language,
    // A thin page (too few listed stories) says noindex; people can still open it.
    isHidden: !head.isListed,
    homeExtras: null,
    // SEO-PASS-1: a saved search's heading is the words people search with ("Sad poems and
    // verse"), the same as its title, so the page's one heading matches the search (Enge,
    // Spencer and Stricchiola, 2023: the title and the heading carry the query); other lists
    // keep their name ("Romance").
    visible: { heading: head.kind === 'saved' ? searchName : name, paragraphs: [description] },
  };
}

/**
 * The first HTML's words: the heading and description, then links to the newest listed stories.
 * Only for a page search engines may list, so a thin tag page adds nothing.
 *
 * @param head - the list's head
 * @param website - its website head
 * @param siteName - the site's name
 * @returns the HTML, or an empty text
 */
export function visibleListWords(
  head: ListPageHead,
  website: WebsiteHead,
  siteName: string,
): string {
  if (!head.isListed) return '';
  const words = visibleWordsHtml(website.visible, siteName);
  if (head.stories.length === 0) return words;
  // Each story is a link to its book page, so crawlers find the books from the list.
  const links = head.stories
    .map(
      (story) =>
        `<li><a href="/s/${encodeURIComponent(story.slug)}">${escapeHtml(story.title)}</a></li>`,
    )
    .join('');
  const storiesHeading = listWordsIn(head.language).searchPages.listPages.storiesHeading;
  const heading = `<h2>${escapeHtml(storiesHeading)}</h2>`;
  return words.replace('</main>', `${heading}<ul>${links}</ul></main>`);
}

/**
 * The page's own address: the category's slug, or the tag as first written, encoded as the app's
 * links encode it (src/features/discovery/lib/listAddresses.ts).
 *
 * @param head - the list's head
 * @returns the path in no language ("/discover/g/romance"); appPagePathIn() puts the language in
 */
export function listPagePath(head: ListPageHead): string {
  // SAVED-1: a saved search's address is its slugs in their one order ("/discover/poetry/sad").
  if (head.kind === 'saved') return `/discover/${head.key}`;
  const letters: Record<Exclude<ListPageKind, 'saved'>, string> = {
    category: 'c',
    tag: 't',
    genre: 'g',
    mood: 'm',
  };
  const letter = letters[head.kind];
  return `/discover/${letter}/${encodeURIComponent(head.key)}`;
}

/**
 * Whether an address names a tag in the other English spelling than its own (S1-E18-19): the
 * database finds "Humour" and answers with the tag Humor. Capitals, accents and spaces are not a
 * spelling: "/discover/t/humor" still opens as it is, with the canonical link to the tag.
 *
 * @param address - the address asked for
 * @param head - the list the database found for it
 * @returns true when the address should forward to the tag's own
 */
function hasOtherSpelling(address: ListPageAddress, head: ListPageHead): boolean {
  if (address.kind !== 'tag') return false;
  return plainTagName(address.key) !== plainTagName(head.key);
}

/**
 * A tag's name the way the database compares names (normalise_tag()): small letters, no accents,
 * single spaces.
 *
 * @param name - a tag as an address or the database writes it
 * @returns the plain name
 */
function plainTagName(name: string): string {
  return name.normalize('NFD').replace(/\p{M}/gu, '').trim().replace(/\s+/gu, ' ').toLowerCase();
}

/**
 * Answers a request for a category, tag, genre or mood page with the app's page and its head.
 *
 * @param request - the incoming GET request
 * @param host - how to read index.html and the head
 * @returns the page with its tags and words; noindex for an unknown or thin list; unchanged when
 *   the database can't be reached or for any other address
 */
export async function handleListPage(request: Request, host: ListPageHeadHost): Promise<Response> {
  // Step 1: the page itself; anything but a list address goes out as it is.
  const url = new URL(request.url);
  const address = parseListPageAddress(url.pathname);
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
  // Step 2: the head; when the database can't be reached, the page still loads, unchanged.
  let head: ListPageHead | null;
  try {
    head = await host.findHead(address);
  } catch {
    console.warn(
      'List page head: the database could not be reached; the page went out without tags.',
    );
    return standInPage(html, page.status, headers);
  }
  // Step 3: no such category or tag: nothing to list, so a 404 (S1-E1-13).
  if (head === null) {
    return missingPageAnswer(html, headers);
  }
  // Step 4 (S1-E18-19): the tag's other English spelling ("/discover/t/Humour") forwards to it.
  if (hasOtherSpelling(address, head)) {
    return new Response(null, {
      status: 301,
      headers: { Location: `${appPagePathIn(address.language, listPagePath(head))}${url.search}` },
    });
  }
  // Step 5: the tags, the title and the words.
  const part = pageFromSearch(url.searchParams) ?? 1;
  const answer = { origin: url.origin, status: page.status, headers, openLanguages, part };
  return listPageResponse(html, head, answer);
}

/**
 * Writes a list page's head and words into index.html.
 *
 * @param html - the app's index.html
 * @param head - the list's head
 * @param page - the site's origin, the answer's status, its headers, the open languages and
 *   the part of the list the address names ("?page=3", S1-E5-35)
 * @returns the answer
 */
function listPageResponse(
  html: string,
  head: ListPageHead,
  page: {
    origin: string;
    status: number;
    headers: Headers;
    openLanguages: readonly AppPageLanguage[];
    part: number;
  },
): Response {
  const siteName = siteNameOf(html);
  const listHead = listWebsiteHead(head, siteName);
  const partTitle = titleOfListPart(listHead.title, page.part, head.language);
  const website = { ...listHead, title: partTitle, tabTitle: partTitle };
  if (website.isHidden) page.headers.set('X-Robots-Tag', 'noindex');
  // LANG-2: the page names itself canonical in its own language and links its other languages.
  // S1-E5-35: so does a later part of the list, which has no copy with the same stories elsewhere.
  const path = listPagePath(head);
  const tags = websiteHeadTags(website, {
    url: `${page.origin}${pageAddress(appPagePathIn(head.language, path), page.part)}`,
    siteName,
    origin: page.origin,
    ...(page.part === 1
      ? { alternates: appPageAlternates(page.origin, path, page.openLanguages) }
      : {}),
  });
  // "Poezie · De citit gratuit, capitol cu capitol · SiteName" (SEO-FIX-4's 50 to 60 rule).
  const title = documentTitleOf(website, siteName, searchTitleExtras(head.kind, website.language));
  const titled = withMarkedTitle(withLanguage(html, website.language), title, siteName);
  // SEO-PASS-1: a page search engines may list also says what it is in schema.org.
  const dataTag = website.isHidden
    ? ''
    : listPageDataTag(
        {
          heading: website.visible?.heading ?? listPageName(head),
          description: website.description,
          language: head.language,
          path,
          stories: head.stories,
        },
        { siteName, origin: page.origin },
      );
  const changed = injectIntoHead(titled, null, dataTag === '' ? tags : `${tags}\n    ${dataTag}`);
  const withWords = injectIntoRoot(changed, visibleListWords(head, website, siteName));
  return new Response(withWords, { status: page.status, headers: page.headers });
}
