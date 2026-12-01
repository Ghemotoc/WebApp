/**
 * languagePickerChoices: the small rules of the language field (bundle RTL-2; Robert, 30 Nov
 * 2026: a story's language may be any ISO 639-3 language, shown "Venetian (vec)", picked by
 * typing like Genres, with the 10 most used story languages offered while the field is empty).
 *
 * Who calls it: components/LanguagePicker.tsx. Pure functions, so they are unit-tested. With about
 * 7,900 languages, every name is folded once (searchIndex) and a keystroke only compares text: no
 * browser name lookup happens while the writer types.
 */
import { foldForSearch, type LanguageChoice } from '@/lib/language-names';
import { worldLanguageEnglishName } from '@/lib/world-languages';

/** How many matches the pop-up list shows while typing; more would be a wall nobody reads. */
export const LISTED_MATCH_LIMIT = 50;

/** One language ready to search: the choice and its names, folded once. */
export interface SearchableLanguage {
  choice: LanguageChoice;
  /** The label in the interface language, folded: "veneta (vec)". */
  foldedLabel: string;
  /** The ISO English name, folded, so "venetian" also finds "Venetă (vec)" in Romanian. */
  foldedEnglishName: string;
}

/**
 * Folds every language's names once, for fast searching.
 *
 * @param choices - every language the field offers, in their order
 * @returns the same languages, each with its folded names
 */
export function searchIndex(choices: readonly LanguageChoice[]): SearchableLanguage[] {
  return choices.map((choice) => ({
    choice,
    foldedLabel: foldForSearch(choice.label),
    foldedEnglishName: foldForSearch(worldLanguageEnglishName(choice.code)),
  }));
}

/**
 * The languages that match what was typed, best first: a name or code that starts with the text
 * before one that only contains it ("rom" lists Romanian before Aromanian).
 *
 * @param index - every language, folded (searchIndex())
 * @param typed - what the writer typed
 * @returns the matching languages, in that order, and how many there are in all
 */
export function matchingLanguages(
  index: readonly SearchableLanguage[],
  typed: string,
): { listed: LanguageChoice[]; matchCount: number } {
  const wanted = foldForSearch(typed.trim());
  if (wanted === '') return { listed: [], matchCount: 0 };
  // Step 1: split the matches into those that start with the text and those that contain it.
  const starting: LanguageChoice[] = [];
  const containing: LanguageChoice[] = [];
  for (const language of index) {
    const names = [language.foldedLabel, language.foldedEnglishName, language.choice.code];
    if (names.some((name) => name.startsWith(wanted))) starting.push(language.choice);
    else if (names.some((name) => name.includes(wanted))) containing.push(language.choice);
  }
  // Step 2: the first ones for the pop-up list, and the full count for the line under the field.
  const matches = [...starting, ...containing];
  return { listed: matches.slice(0, LISTED_MATCH_LIMIT), matchCount: matches.length };
}

/**
 * The language that typed text names exactly: its whole label (what picking from the pop-up list
 * puts in the field) or its code.
 *
 * @param typed - what is in the field
 * @param choices - every language the field offers
 * @returns the language's code, or null when the text names none exactly
 */
export function findLanguage(typed: string, choices: readonly LanguageChoice[]): string | null {
  const wanted = typed.trim();
  if (wanted === '') return null;
  const byLabel = choices.find((choice) => choice.label === wanted);
  if (byLabel !== undefined) return byLabel.code;
  const byCode = choices.find((choice) => choice.code === wanted.toLowerCase());
  return byCode?.code ?? null;
}

/**
 * The languages the empty field offers: the most used story languages that the field offers at
 * all, in their order of use, leaving out the one already chosen.
 *
 * @param choices - every language the field offers
 * @param mostUsedCodes - the most used story languages, most used first
 * @param chosenCode - the language chosen now, or '' for none
 * @returns the suggestions
 */
export function suggestedLanguages(
  choices: readonly LanguageChoice[],
  mostUsedCodes: readonly string[],
  chosenCode: string,
): LanguageChoice[] {
  const byCode = new Map(choices.map((choice) => [choice.code, choice]));
  const suggestions: LanguageChoice[] = [];
  for (const code of mostUsedCodes) {
    const choice = byCode.get(code);
    if (choice !== undefined && code !== chosenCode) suggestions.push(choice);
  }
  return suggestions;
}
