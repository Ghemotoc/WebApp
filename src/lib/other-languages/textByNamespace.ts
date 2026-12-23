/**
 * Sorts one language's text files into the shape i18next wants (S1-E18-01).
 *
 * Why the languages in this folder load differently from English and Romanian: a feature brings its
 * own English and Romanian text with its code (src/lib/namespace-translations.ts). Eight more
 * languages there would send every reader the words of nine languages they don't read. So each of
 * these languages is one built file with every text it has, asked for only by somebody who reads in
 * it, and kept by the browser afterwards. A text that isn't translated yet reads in English, never in
 * Romanian (src/lib/i18n.ts, fallbackLng).
 * How a translation lands: add src/locales/<code>/<file>.json; nothing here changes. Staff pages stay
 * in English and Romanian, so a language has no staff files (npm run i18n:check refuses them).
 * Who calls it: the files beside it, one a language, which src/lib/i18n-loading.ts downloads.
 */

/**
 * Names each file's text by its namespace.
 *
 * @param files - the files Vite found, by path ("../../locales/sv/common.json")
 * @returns for example { common: {...}, reading: {...} }; empty while the language has no files
 */
export function textByNamespace(
  files: Record<string, Record<string, unknown>>,
): Record<string, Record<string, unknown>> {
  const texts: Record<string, Record<string, unknown>> = {};
  for (const [path, text] of Object.entries(files)) {
    // "../../locales/sv/common.json" holds the namespace "common".
    const namespace =
      path
        .split('/')
        .pop()
        ?.replace(/\.json$/, '') ?? path;
    texts[namespace] = text;
  }
  return texts;
}
