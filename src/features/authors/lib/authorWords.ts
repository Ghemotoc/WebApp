/**
 * Small decisions about the words on a classic writer's page: the years, the languages and which
 * language a text is shown in (story S1-E5-17).
 *
 * Who calls it: the components in src/features/authors/components. What it calls: languageNameIn.
 */
import { languageNameIn } from '@/lib/language-names';
import { dateLocaleFor } from '@/lib/romania-time';
import type { ClassicAuthorTexts } from '@/lib/classicAuthorTexts';

import type { AuthorPageData } from '../api/authorPage';

/** Which years are known, so which label stands before them. */
export type YearsLabel = 'lived' | 'born' | 'died';

/** The years of a writer, ready to show. */
export interface AuthorYears {
  label: YearsLabel;
  text: string;
}

/**
 * The writer's years.
 *
 * @param author - the years of birth and death; negative before Christ
 * @param beforeChrist - writes a year before Christ ("700 BC")
 * @returns "1839–1889" with "lived", one year with "born" or "died", or null when both are unknown
 */
export function authorYears(
  author: Pick<AuthorPageData, 'birthYear' | 'diedYear'>,
  beforeChrist: (year: number) => string,
): AuthorYears | null {
  const { birthYear, diedYear } = author;
  const written = (year: number) => (year < 0 ? beforeChrist(-year) : String(year));
  if (birthYear !== null && diedYear !== null) {
    return { label: 'lived', text: `${written(birthYear)}–${written(diedYear)}` };
  }
  if (birthYear !== null) return { label: 'born', text: written(birthYear) };
  if (diedYear !== null) return { label: 'died', text: written(diedYear) };
  return null;
}

/** The most languages the facts line names; a writer translated by mistake never fills it. */
const mostLanguagesNamed = 3;

/**
 * The languages a writer wrote in, as one line that starts with a capital: "French and English".
 *
 * @param languages - the language codes, the most used first
 * @param pageLanguage - the language of the page
 * @returns the names
 */
export function writtenInNames(languages: readonly string[], pageLanguage: string): string {
  const names = languages
    .slice(0, mostLanguagesNamed)
    .map((code) => languageNameIn(code, pageLanguage));
  const line = new Intl.ListFormat(dateLocaleFor(pageLanguage), { type: 'conjunction' }).format(
    names,
  );
  return line.charAt(0).toLocaleUpperCase(pageLanguage) + line.slice(1);
}

/** A text and the language it is in, for screen readers (WCAG 3.1.2). */
export interface TextInLanguage {
  text: string;
  language: string;
}

/**
 * One text in the page's language, or in English when the page's language has none yet.
 *
 * @param texts - the writer's texts by language
 * @param field - which text
 * @param pageLanguage - the language of the page
 * @returns the text with its language, or null when neither has it
 */
export function authorTextFor(
  texts: AuthorPageData['texts'],
  field: keyof ClassicAuthorTexts,
  pageLanguage: string,
): TextInLanguage | null {
  for (const language of [pageLanguage, 'en']) {
    const text = texts[language]?.[field];
    if (text !== undefined) return { text, language };
  }
  return null;
}
