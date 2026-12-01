/**
 * Every language of the world a story may be written in: every ISO 639-3 language, with the
 * two-letter ISO 639-1 code where one exists (story S1-E3-01; Robert, 26 Nov 2026: "Add also all
 * languages to the language of the work"; bundle RTL-2, Robert, 30 Nov 2026: any ISO 639-3
 * language, shown with its code, "Venetian (vec)").
 *
 * Who uses it: the writer's language field (src/features/writing/hooks/useStoryFormOptions.ts,
 * which also serves "Add a language") and the staff classics form. Only the writing and staff
 * screens import it, so its long table stays out of the reader's first load.
 * What it calls: the generated table (world-language-table.ts) for the codes and English names,
 * and the browser's Intl.DisplayNames for the name in the interface language where it knows one.
 * The database keeps the same codes in public.world_language_codes() and refuses any other;
 * world-languages.test.ts fails when the two lists differ. The site's own interface and email
 * languages are a separate, short list (src/schemas/interfaceLanguages.ts) and don't change.
 */
import type { LanguageChoice } from './language-names';
import { worldLanguageTable } from './world-language-table';

/** Each code's English name from ISO 639-3, read once from the table. */
const englishNames: ReadonlyMap<string, string> = new Map(
  worldLanguageTable.split('\n').map((line) => {
    const [code = '', englishName = ''] = line.split('\t');
    return [code, englishName];
  }),
);

/** The codes, in alphabetical order of the code: two letters where ISO 639-1 has one, else three. */
export const worldLanguageCodes: readonly string[] = [...englishNames.keys()];

/**
 * The English name ISO 639-3 gives a language.
 *
 * @param code - a code from worldLanguageCodes, such as 'vec'
 * @returns "Venetian", or the code itself when it isn't on the list
 */
export function worldLanguageEnglishName(code: string): string {
  return englishNames.get(code) ?? code;
}

/**
 * The name of a language in the interface language, starting with a capital: the browser's name
 * where it knows the language ("Venetă" in Romanian), the ISO English name where it doesn't
 * ("Ladin"), so no language is ever shown as a bare code.
 *
 * @param code - the language
 * @param names - the browser's names in the interface language, or null when it has none
 * @param interfaceLanguage - the interface language, for the capital letter
 * @returns the name
 */
function nameInInterface(code: string, names: Intl.DisplayNames | null, interfaceLanguage: string) {
  const browserName = names?.of(code);
  const name = browserName === undefined || browserName === code ? null : browserName;
  const chosen = name ?? worldLanguageEnglishName(code);
  return chosen.charAt(0).toLocaleUpperCase(interfaceLanguage) + chosen.slice(1);
}

/**
 * The browser's language names in one language, or null when the browser can't give them.
 *
 * @returns the names, which answer undefined for a language they don't know
 */
function browserNames(interfaceLanguage: string): Intl.DisplayNames | null {
  try {
    return new Intl.DisplayNames([interfaceLanguage], { type: 'language', fallback: 'none' });
  } catch {
    // A very old browser: the English names from ISO still name every language.
    return null;
  }
}

/** The choices already built, by interface language, so the long list is named only once. */
const builtChoices = new Map<string, LanguageChoice[]>();

/**
 * Every language as a choice for the writer's language field, labelled "Name (code)" in the
 * interface language ("Venetian (vec)", "Venetă (vec)") and sorted by that name.
 *
 * @param interfaceLanguage - the language the field is written in, such as 'ro'
 * @returns one choice per language; the same array on every call for the same language
 */
export function worldLanguageChoices(interfaceLanguage: string): readonly LanguageChoice[] {
  // Step 1: reuse the list made earlier for this interface language.
  const built = builtChoices.get(interfaceLanguage);
  if (built !== undefined) return built;
  // Step 2: name each language once, with its code after the name.
  const names = browserNames(interfaceLanguage);
  const choices = worldLanguageCodes.map((code) => ({
    code,
    label: `${nameInInterface(code, names, interfaceLanguage)} (${code})`,
  }));
  // Step 3: sort by the names the way the interface language sorts them (ș after s in Romanian).
  const collator = new Intl.Collator(interfaceLanguage);
  choices.sort((first, second) => collator.compare(first.label, second.label));
  builtChoices.set(interfaceLanguage, choices);
  return choices;
}
