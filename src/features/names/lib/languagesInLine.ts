/**
 * languagesInLine: writes the languages of a name in one line, the way each interface language does
 * (S1-E3-28).
 *
 * Who uses it: useNameOrigin and useLanguagesLine. What it calls: nothing.
 */

/** The interface languages that write a language's name with a capital letter everywhere. */
const capitalEverywhere: ReadonlySet<string> = new Set(['en', 'de']);

/**
 * Joins the languages with commas. Only the first word of a line starts with a capital letter, except
 * in English and German: "Danois, norvégien", but "Danish, Norwegian" (LANGUAGES, 1 Jan 2027).
 *
 * @param labels - the languages, as the page names them, each with a capital first letter
 * @param pageLanguage - the interface language's code
 * @returns the line
 */
export function languagesInLine(labels: readonly string[], pageLanguage: string): string {
  const [first = '', ...others] = labels;
  const following = capitalEverywhere.has(pageLanguage)
    ? others
    : others.map((label) => label.charAt(0).toLocaleLowerCase(pageLanguage) + label.slice(1));
  return [first, ...following].join(', ');
}
