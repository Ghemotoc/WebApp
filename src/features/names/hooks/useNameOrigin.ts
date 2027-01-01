/**
 * useNameOrigin, useLanguagesLine, oneNameIn and spokenLanguageOf: the languages a name is used in, for the eye and for a
 * screen reader (S1-E3-28).
 *
 * Who calls them: NameCard, TenNames and HelpMePick. What they call: languagesInLine and the
 * locale file.
 */
import type { NamesKind } from '@/lib/characterNames';

import type { NameCardData, NameLanguage } from '../api/characterNames';
import { languagesInLine } from '../lib/languagesInLine';
import { useNamesTranslation } from '../registerNamesTranslations';

import { useNamesKind } from './useNamesKind';

/**
 * What one name of a language is called.
 *
 * @param language - the language
 * @param kind - first or last names
 * @returns "Swedish first name" or "Swedish last name"; undefined without a known language
 */
export function oneNameIn(language: NameLanguage, kind: NamesKind): string | undefined {
  return kind === 'last' ? language.last_one : language.first_one;
}

/** "First name" or "Last name", for a name without a known language. */
function usePlainOrigin(): string {
  const { t } = useNamesTranslation();
  return t(useNamesKind() === 'last' ? 'list.lastName' : 'list.firstName');
}

/**
 * Gives the function that words a name's languages.
 *
 * @returns a function: "Swedish first name" for one language, "Danish, Swedish" for two, "First
 *   name" for a name without a known language; "last name" on the pages with last names
 */
export function useNameOrigin(): (name: NameCardData) => string {
  const { i18n } = useNamesTranslation();
  const kind = useNamesKind();
  const plainWords = usePlainOrigin();
  return ({ languages }) => {
    const [only, second] = languages;
    if (only === undefined) return plainWords;
    if (second === undefined) return oneNameIn(only, kind) ?? plainWords;
    return languagesInLine(
      languages.map((language) => language.label ?? ''),
      i18n.language,
    );
  };
}

/**
 * Gives the function that names only the languages, for the small cards (Sasha, 1 Jan 2027).
 *
 * @returns a function: "Norwegian" or "Dutch, Estonian"; "First name" without a known language
 */
export function useLanguagesLine(): (name: NameCardData) => string {
  const { i18n } = useNamesTranslation();
  const plainWords = usePlainOrigin();
  return ({ languages }) => {
    if (languages.length === 0) return plainWords;
    return languagesInLine(
      languages.map((language) => language.label ?? ''),
      i18n.language,
    );
  };
}

/**
 * The language a screen reader says the name in: the one it is used in, when there is only one.
 *
 * @param name - the name
 * @returns the language's code, or undefined to leave it to the page's language
 */
export function spokenLanguageOf(name: NameCardData): string | undefined {
  return name.languages.length === 1 ? (name.languages[0]?.code ?? undefined) : undefined;
}
