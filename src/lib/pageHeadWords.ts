/**
 * The search title and description of three public pages that had none: Search, a series and the
 * shared parts of a story's plan in Story Atlas (bundle FOOTER-SEO-1, part 2; the SEO thread's
 * copy, approved by Robert on 19 Dec 2026, section "Titles and descriptions for pages that have
 * none").
 *
 * Why it exists: those pages went out with the product's name as their only title and no
 * description, so search results showed nothing useful. The server writes these words into the
 * first HTML (server/search-page-head.ts, server/series-head.ts, server/sample-atlas-head.ts) and
 * the screens use the same titles once the app starts (SearchPage, PublicSeriesPage), so the
 * browser tab and the search result agree.
 * Where the words live: src/locales/<language>/searchPages.json (plainPages), a website-only locale file (search
 * text never reaches the apps). Both languages are read here, so the server needs no i18next.
 * S1-E5-17 adds the pages of classic writers (server/author-head.ts, AuthorPage).
 * Who calls it: the server head files above and the screens.
 * What it calls: fitSearchTitle (src/lib/searchTitle.ts) for the 60-character rule and
 * otherLanguageTexts.ts for the languages besides these two.
 */
import englishSearchPages from '../locales/en/searchPages.json';
import romanianSearchPages from '../locales/ro/searchPages.json';
import { textsInLanguage } from './otherLanguageTexts';
import { firstTitleThatFits, fitSearchTitle } from './searchTitle';
import { wholeNumberWords } from './whole-number';

/** A page's search words: the full <title> and the description. */
export interface PageHeadWords {
  /** The <title> text, at most 60 characters where the work's own name allows it. */
  title: string;
  /** The description for search results and share cards (about 150 to 160 characters). */
  description: string;
  /** The page's heading in the first HTML: the title without the site's name or extra words. */
  heading: string;
}

/** The words for a language, with English for a text it doesn't have (S1-E18-02). */
function wordsFor(language: string) {
  return textsInLanguage(language, 'searchPages', {
    en: englishSearchPages,
    ro: romanianSearchPages,
  }).plainPages;
}

/**
 * Puts values into a text's placeholders ("{{seriesTitle}}" → "The Salt Mine").
 *
 * @param template - the text from the locale file
 * @param values - the value for each placeholder; a placeholder with no value is left as it is
 * @returns the filled-in text
 */
export function fillPageHeadWords(template: string, values: Record<string, string>): string {
  return template.replace(/\{\{(\w+)\}\}/g, (placeholder, name: string) =>
    Object.hasOwn(values, name) ? (values[name] ?? '') : placeholder,
  );
}

/**
 * Search's words (/search).
 *
 * @param language - the page's language ("en" at the plain address)
 * @param productName - the product's name from the brand settings
 * @returns "Search free stories, poems and classics · <name>" and the description
 */
export function searchPageHeadWords(language: string, productName: string): PageHeadWords {
  const words = wordsFor(language).search;
  return {
    title: fitSearchTitle(words.title, [], productName),
    description: fillPageHeadWords(words.description, { productName }),
    heading: words.title,
  };
}

/** What a series' words need to know. */
export interface SeriesHeadFacts {
  /** The series' name, as its writer wrote it. */
  seriesTitle: string;
  /** The writer's pen name, else "@username" (never a real name: Robert, 11 Dec 2026). */
  author: string;
  /** How many books a visitor sees in the series. */
  bookCount: number;
}

/**
 * A series' words (/series/<slug>).
 *
 * @param language - the page's language
 * @param facts - the series' name, its writer and its number of books
 * @returns the title (with "free online" only when it fits) and the description, its number of
 *   books in the language's own plural form
 */
export function seriesPageHeadWords(language: string, facts: SeriesHeadFacts): PageHeadWords {
  const words = wordsFor(language).series;
  const values = {
    seriesTitle: facts.seriesTitle,
    author: facts.author,
    bookCount: String(facts.bookCount),
  };
  // Romanian says "3 cărți" but "20 de cărți", so the plural form picks the sentence.
  const form = new Intl.PluralRules(language).select(facts.bookCount);
  const descriptions: Partial<Record<Intl.LDMLPluralRule, string>> = {
    one: words.descriptionOne,
    few: words.descriptionFew,
  };
  const description = descriptions[form] ?? words.descriptionMany;
  return {
    title: firstTitleThatFits([
      fillPageHeadWords(words.title, values),
      fillPageHeadWords(words.titleShort, values),
      facts.seriesTitle,
    ]),
    description: fillPageHeadWords(description, values),
    heading: facts.seriesTitle,
  };
}

/** What the words of a story's shared plan need to know. */
export interface SampleAtlasHeadFacts {
  /** The story's title. */
  title: string;
  /** The writer's pen name or username, or a classic's real author. */
  author: string;
}

/**
 * The words of a story's shared plan in Story Atlas (/s/<story>/atlas/<area>).
 *
 * @param language - the page's language
 * @param facts - the story's title and author
 * @param productName - the product's name from the brand settings
 * @returns the title ("<title>: characters, places and story map" when it fits) and description
 */
export function sampleAtlasPageHeadWords(
  language: string,
  facts: SampleAtlasHeadFacts,
  productName: string,
): PageHeadWords {
  const words = wordsFor(language).sampleAtlas;
  const values = { title: facts.title, author: facts.author, productName };
  return {
    title: firstTitleThatFits([
      fillPageHeadWords(words.title, values),
      fillPageHeadWords(words.titleShort, values),
      facts.title,
    ]),
    description: fillPageHeadWords(words.description, values),
    heading: fillPageHeadWords(words.title, values),
  };
}

/** What a classic writer's words need to know (S1-E5-17). */
export interface ClassicAuthorHeadFacts {
  name: string;
  /** How many different works a reader finds on the page. */
  worksCount: number;
  /** The title of the work to start with. */
  bestTitle: string;
  hasBiography: boolean;
  hasFunFact: boolean;
  /** False for a writer who is alive, or whose year of death nobody knows. */
  isKnownDead: boolean;
}

/** The longest description search results show in full. */
const longestDescription = 155;

/**
 * The words of a classic writer's page (/authors/<slug>).
 *
 * They promise only what the page has: the life when there is a biography, the fun fact when there
 * is one (Robert, 22 Dec 2026: "Ion Creangă: life, fun fact and 15 works to read free").
 *
 * @param language - the page's language
 * @param facts - the writer's name, works and which texts exist
 * @returns the title, the description and the name as the heading
 */
export function classicAuthorPageHeadWords(
  language: string,
  facts: ClassicAuthorHeadFacts,
): PageHeadWords {
  const words = wordsFor(language).classicAuthor;
  // Step 1: "15 works"; Romanian says "15 opere" but "20 de opere".
  const isFew = new Intl.PluralRules(language).select(facts.worksCount) === 'few';
  const count = wholeNumberWords(facts.worksCount, language);
  const works = fillPageHeadWords(isFew ? words.worksFew : words.worksMany, { count });
  const values = { name: facts.name, works, best: facts.bestTitle };
  // Step 2: the titles the page can keep, the fullest first.
  const titles = [
    ...(facts.hasBiography && facts.hasFunFact ? [words.titleLifeAndFact] : []),
    ...(facts.hasBiography ? [words.titleLife] : []),
    words.titleWorks,
    words.titleShort,
  ];
  // Step 3: the description, with the work to start with when there is room for it.
  const life = facts.isKnownDead ? words.descriptionLife : words.descriptionLiving;
  const sentence = fillPageHeadWords(facts.hasBiography ? life : words.descriptionWorks, values);
  const withBest = `${sentence} ${fillPageHeadWords(words.startWith, values)}`;
  return {
    title: firstTitleThatFits(titles.map((title) => fillPageHeadWords(title, values))),
    description: withBest.length <= longestDescription ? withBest : sentence,
    heading: facts.name,
  };
}
