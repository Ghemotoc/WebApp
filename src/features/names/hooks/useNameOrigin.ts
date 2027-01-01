/**
 * useNameOrigin, useLanguagesLine and spokenLanguageOf: the languages a name is used in, for the eye and for a
 * screen reader (S1-E3-28).
 *
 * Who calls them: NameCard, TenNames and HelpMePick. What they call: languagesInLine and the
 * locale file.
 */
import type { NameCardData } from '../api/characterNames';
import { languagesInLine } from '../lib/languagesInLine';
import { useNamesTranslation } from '../registerNamesTranslations';

/**
 * Gives the function that words a name's languages.
 *
 * @returns a function: "Swedish first name" for one language, "Danish, Swedish" for two, "First
 *   name" for a name without a known language
 */
export function useNameOrigin(): (name: NameCardData) => string {
  const { t, i18n } = useNamesTranslation();
  return ({ languages }) => {
    const [only, second] = languages;
    if (only === undefined) return t('list.firstName');
    if (second === undefined) return only.first_one ?? t('list.firstName');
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
  const { t, i18n } = useNamesTranslation();
  return ({ languages }) => {
    if (languages.length === 0) return t('list.firstName');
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
