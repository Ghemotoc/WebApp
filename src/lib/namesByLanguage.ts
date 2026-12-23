/**
 * Names by language: a genre, a mood or a tag has a name in each interface language, and a screen
 * shows the reader's (story S1-E18-16; Robert, 23 Dec 2026).
 *
 * Who calls it: src/features/writing/api/genres.ts and moods.ts and src/features/tags/api/.
 * What it calls: nothing.
 */

/** A name for each language code. English and Romanian are always there. */
export interface NamesByLanguage {
  en: string;
  ro: string;
  [languageCode: string]: string;
}

/**
 * Turns a JSON object of names into a plain record, keeping only text values.
 *
 * @param value - names as the database sent them; anything else counts as no names
 * @returns for example {"ro": "Fantezie", "en": "Fantasy"}
 */
export function namesFrom(value: unknown): Record<string, string> {
  if (value === null || typeof value !== 'object' || Array.isArray(value)) return {};
  const names: Record<string, string> = {};
  for (const [language, name] of Object.entries(value)) {
    if (typeof name === 'string') names[language] = name;
  }
  return names;
}

/**
 * The name in the reader's language: the exact code, then its base language, then English.
 *
 * @param names - the names by language
 * @param language - the interface language ("ro", "en-GB", "sv")
 * @returns the name to show
 */
export function nameInLanguage(names: NamesByLanguage, language: string): string {
  const baseLanguage = language.split('-')[0] ?? language;
  return names[language] ?? names[baseLanguage] ?? names.en;
}
