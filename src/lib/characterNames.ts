/**
 * The addresses, the letters and the search words of the pages with names for characters
 * (S1-E3-28): /character-names, one page for each language, and the lists by letter. The last
 * names have the same pages under /character-last-names (S1-E3-34). The two never share a page.
 *
 * Why it is here and not in the feature: the server writes the same title, description and links
 * into the first HTML (server/names-head.ts) as the screens show once the app starts, so a search
 * result and the browser tab agree.
 * Where the words live: `plainPages.characterNames` and `plainPages.characterLastNames`, which
 * holds only what differs, in src/locales/<language>/searchPages.json
 * (written by SEO, 31 Dec 2026).
 * Who calls it: src/features/names and server/names-head.ts. What it calls: fillPageHeadWords and
 * textsInLanguage, both free of React.
 */
import englishSearchPages from '../locales/en/searchPages.json';
import romanianSearchPages from '../locales/ro/searchPages.json';
import { textsInLanguage } from './otherLanguageTexts';
import { fillPageHeadWords, type PageHeadWords } from './pageHeadWords';

/** The address of the names that have no known language. */
export const unknownLanguageSlug = 'not-known';

/** First names or last names. */
export type NamesKind = 'first' | 'last';

/** The main page of each kind. */
const mainPathOf: Readonly<Record<NamesKind, string>> = {
  first: '/character-names',
  last: '/character-last-names',
};

/** One page of the names: the main page, a language, a letter of it or a later page. */
export interface NamesAddress {
  kind: NamesKind;
  /** "swedish", or null for the main page. */
  languageSlug: string | null;
  /** "t" or "a-ring"; empty for a language's own page and for a language with one list. */
  letter: string;
  /** The page of the list, from 1. */
  page: number;
}

/** The letters whose address is a name, because an address holds only a to z. */
const namedLetters: Readonly<Record<string, string>> = {
  'a-circumflex': 'Â',
  'a-umlaut': 'Ä',
  'a-ring': 'Å',
  'a-breve': 'Ă',
  ae: 'Æ',
  'i-circumflex': 'Î',
  'n-tilde': 'Ñ',
  'o-umlaut': 'Ö',
  'o-slash': 'Ø',
  's-comma': 'Ș',
  't-comma': 'Ț',
  // Names that start with none of the letters, such as names in another alphabet.
  other: '#',
};

/**
 * A letter as people read it.
 *
 * @param slug - the letter in an address ("t", "a-ring")
 * @returns "T", "Å"
 */
export function letterOfSlug(slug: string): string {
  return namedLetters[slug] ?? slug.toUpperCase();
}

/**
 * The address of one page, without a language in front.
 *
 * @param address - which page
 * @returns "/character-names/swedish/t/2"; page 1 has no number
 */
export function characterNamesPath({ kind, languageSlug, letter, page }: NamesAddress): string {
  const parts = [mainPathOf[kind], languageSlug, letter, page > 1 ? String(page) : null];
  return parts.filter((part) => part !== null && part !== '').join('/');
}

/**
 * Every address: the language, then the letter, then a page number. A language and a letter hold
 * only a to z and hyphens. A number goes from 2 to 999, because page 1 has none.
 */
const namesAddressPattern =
  /^\/character-(last-)?names(?:\/([a-z][a-z-]{0,40})(?:\/([a-z][a-z-]{0,40}))?(?:\/([2-9]|[1-9]\d{1,2}))?)?\/?$/;

/**
 * Reads an address.
 *
 * @param path - the page's own path, without a language in front
 * @returns which page it is, or null for an address no page can have
 */
export function parseCharacterNamesPath(path: string): NamesAddress | null {
  const match = namesAddressPattern.exec(path);
  if (match === null) return null;
  const [, last, languageSlug = null, letter = '', page = '1'] = match;
  return { kind: last === undefined ? 'first' : 'last', languageSlug, letter, page: Number(page) };
}

/** One question to the database, as the server and the screen both ask it. */
export interface NamesRead {
  /** The function's address in the database's API. */
  target: string;
  body: Record<string, string | number | null>;
}

/**
 * The question a page's first screen asks. The server asks the same one, so its answer, with the
 * random name in it, serves the first HTML and the screen.
 *
 * @param address - which page
 * @param language - the page's language
 * @returns character_names_page() for the main page and a language, character_names_list() for a
 *   letter or a later page
 */
export function namesReadOf(address: NamesAddress, language: string): NamesRead {
  const { kind, languageSlug, letter, page } = address;
  const shared = { wanted_kind: kind, wanted_language: language, name_language: languageSlug };
  if (languageSlug === null || (letter === '' && page === 1)) {
    return { target: 'rpc/character_names_page', body: shared };
  }
  return {
    target: 'rpc/character_names_list',
    body: { ...shared, name_letter: letter, page_number: page },
  };
}

/** How a language's names are called in the page's language ("Swedish names"). */
export interface LanguageNameWords {
  names?: string;
  first_many?: string;
  /** "Swedish last names". */
  last_many?: string;
}

/**
 * The words of the page's language, with English where one is missing.
 *
 * @param language - the page's language
 * @param kind - first or last names; the last names' words stand in place of the first names' ones
 * @returns the sentences, still with their gaps
 */
function wordsFor(language: string, kind: NamesKind) {
  const { characterNames, characterLastNames } = textsInLanguage(language, 'searchPages', {
    en: englishSearchPages,
    ro: romanianSearchPages,
  }).plainPages;
  if (kind === 'first') return characterNames;
  const { mainTitle, mainDescriptionOne, mainDescriptionFew, mainDescriptionMany } =
    characterLastNames;
  return {
    ...characterNames,
    ...characterLastNames,
    // These promise no meanings, so they also fit while no last name has one.
    mainTitlePlain: mainTitle,
    mainDescriptionPlainOne: mainDescriptionOne,
    mainDescriptionPlainFew: mainDescriptionFew,
    mainDescriptionPlainMany: mainDescriptionMany,
  };
}

/** What the main page's words depend on. */
export interface NamesMainFacts {
  kind: NamesKind;
  /** How many languages have a page. */
  languageCount: number;
  /** Whether any name has a meaning; without one, no word on the page promises meanings. */
  hasMeanings: boolean;
}

/**
 * The words of the main page.
 *
 * @param language - the page's language
 * @param facts - how many languages there are and whether any name has a meaning
 * @returns the title, the description and the heading
 */
export function namesMainWords(language: string, facts: NamesMainFacts): PageHeadWords {
  const { kind, languageCount, hasMeanings } = facts;
  const words = wordsFor(language, kind);
  // Romanian says "3 limbi" but "20 de limbi", so the plural form picks the sentence.
  const form = new Intl.PluralRules(language).select(languageCount);
  const byForm: Partial<Record<Intl.LDMLPluralRule, string>> = {
    one: hasMeanings ? words.mainDescriptionOne : words.mainDescriptionPlainOne,
    few: hasMeanings ? words.mainDescriptionFew : words.mainDescriptionPlainFew,
  };
  const otherForm = hasMeanings ? words.mainDescriptionMany : words.mainDescriptionPlainMany;
  const description = byForm[form] ?? otherForm;
  return {
    title: hasMeanings ? words.mainTitle : words.mainTitlePlain,
    description: fillPageHeadWords(description, { count: String(languageCount) }),
    heading: words.mainHeading,
  };
}

/** A list's place: its kind, its letter as an address writes it, its page and whether enough names
    of it have a meaning for the title to promise meanings. */
export interface NamesListFacts {
  kind: NamesKind;
  letter: string;
  page: number;
  isWorthListing: boolean;
  /** Whether any name on the page has a meaning; without one, no word promises meanings. */
  hasMeanings: boolean;
}

/**
 * The words of the names without a known language.
 *
 * @param language - the page's language
 * @param list - the list's kind and letter
 * @returns the title, the description and the heading, before the page number
 */
function unknownLanguageWords(language: string, list: NamesListFacts): PageHeadWords {
  const { kind, letter } = list;
  const words = wordsFor(language, kind);
  const end = letter === '' ? '' : `: ${letterOfSlug(letter)}`;
  return {
    title: `${words.notKnownTitle}${end}`,
    description: `${words.notKnownHeading}${end}. ${words.notKnownTitle}.`,
    heading: `${words.notKnownHeading}${end}`,
  };
}

/**
 * The sentences for a language's page, still with their gaps.
 *
 * @param language - the page's language
 * @param list - its kind, and whether any name has a meaning; without one, none is promised
 * @returns the title, the description and the heading
 */
function languageSentences(language: string, list: NamesListFacts): PageHeadWords {
  const words = wordsFor(language, list.kind);
  if (!list.hasMeanings) {
    return {
      title: words.languageTitlePlain,
      description: words.languageDescriptionPlain,
      heading: words.languageHeadingPlain,
    };
  }
  return {
    title: words.languageTitle,
    description: words.languageDescription,
    heading: words.languageHeading,
  };
}

/**
 * The sentences for a letter's page, still with their gaps.
 *
 * @param language - the page's language
 * @param list - whether its names have meanings, and enough of them for the title
 * @returns the title, the description and the heading
 */
function letterSentences(language: string, list: NamesListFacts): PageHeadWords {
  const words = wordsFor(language, list.kind);
  return {
    title: list.isWorthListing ? words.letterTitle : words.letterTitlePlain,
    description: list.hasMeanings ? words.letterDescription : words.letterDescriptionPlain,
    heading: words.letterHeading,
  };
}

/**
 * The words of a language's page, or of one of its lists.
 *
 * @param language - the page's language
 * @param named - how the names are called in it; without `names` the language isn't known
 * @param list - the list's letter, page and meanings
 * @returns the title, the description and the heading; a later page says its number in the title
 */
export function namesLanguageWords(
  language: string,
  named: LanguageNameWords,
  list: NamesListFacts,
): PageHeadWords {
  const words = wordsFor(language, list.kind);
  const values = {
    names: named.names ?? '',
    first_many: named.first_many ?? '',
    last_many: named.last_many ?? '',
    letter: letterOfSlug(list.letter),
  };
  const filled = (template: string) => fillPageHeadWords(template, values);
  // Step 1: the words of this kind of page.
  let page: PageHeadWords;
  if (named.names === undefined) {
    page = unknownLanguageWords(language, list);
  } else {
    const sentences =
      list.letter === '' ? languageSentences(language, list) : letterSentences(language, list);
    page = {
      title: filled(sentences.title),
      description: filled(sentences.description),
      heading: filled(sentences.heading),
    };
  }
  // Step 2: two pages never have the same title.
  if (list.page === 1) return page;
  const title = fillPageHeadWords(words.pageTitle, { title: page.title, page: String(list.page) });
  return { ...page, title };
}
