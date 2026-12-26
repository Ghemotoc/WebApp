/**
 * Which languages a classic writer's texts exist in, and what the page's title may promise
 * (story S1-E5-17).
 *
 * It has no "@/" imports, because the server reads it too: search engines and readers then see the
 * same title. Who calls it: AuthorPage and AuthorLife (src/features/authors) and
 * server/author-head.ts. What it calls: nothing.
 */
import type { ClassicAuthorHeadFacts } from './pageHeadWords';

/** A writer's texts in one language; a text nobody has written yet is missing. */
export interface ClassicAuthorTexts {
  /** Who the writer was, in one line. */
  lede?: string;
  /** The line under it, in larger type. */
  hook?: string;
  /** The biography; an empty line starts a new paragraph. */
  bio?: string;
  fun_fact?: string;
}

/** The texts by language code; empty for a writer without a biography. */
export type ClassicAuthorTextsByLanguage = Record<string, ClassicAuthorTexts>;

/**
 * The languages the biography or the fun fact can be read in: the page's first, then English, then
 * the others.
 *
 * @param texts - the writer's texts by language
 * @param pageLanguage - the language of the page
 * @returns the language codes; empty for a writer without a biography and a fun fact
 */
export function biographyLanguages(
  texts: ClassicAuthorTextsByLanguage,
  pageLanguage: string,
): string[] {
  const written = Object.keys(texts)
    .filter((code) => texts[code]?.bio !== undefined || texts[code]?.fun_fact !== undefined)
    .sort();
  const first = [pageLanguage, 'en'].filter((code) => written.includes(code));
  return [...new Set([...first, ...written])];
}

/** The parts of the page the title and the description talk about. */
export interface ClassicAuthorPromise {
  name: string;
  worksCount: number;
  bestTitle: string;
  texts: ClassicAuthorTextsByLanguage;
  diedYear: number | null;
}

/**
 * What the title and description may say: the life and the fun fact only when a reader sees them.
 *
 * @param author - the page
 * @param pageLanguage - the language of the page
 * @returns the facts for classicAuthorPageHeadWords()
 */
export function classicAuthorHeadFacts(
  author: ClassicAuthorPromise,
  pageLanguage: string,
): ClassicAuthorHeadFacts {
  // The texts a reader sees first: those in the page's language, or in English.
  const [firstLanguage] = biographyLanguages(author.texts, pageLanguage);
  const shown = firstLanguage === undefined ? undefined : author.texts[firstLanguage];
  return {
    name: author.name,
    worksCount: author.worksCount,
    bestTitle: author.bestTitle,
    hasBiography: shown?.bio !== undefined,
    hasFunFact: shown?.fun_fact !== undefined,
    isKnownDead: author.diedYear !== null,
  };
}
