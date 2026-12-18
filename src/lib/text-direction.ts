/**
 * Which way a language's text runs, and the lang and dir attributes for an element written in it
 * (bundle RTL-1; Robert, 30 Nov 2026: Hebrew, Yiddish, Arabic and Persian, Farsi and Dari, read
 * and written right to left).
 *
 * Why one place: every element that holds a writer's or a classic's words already carries the
 * story's language in `lang` (WCAG 3.1.2). The same element needs `dir="rtl"` when that language
 * runs right to left, so the text, its alignment, a poem's indents and a play's columns mirror.
 * The interface itself (Romanian and English) stays left to right, so only the story's own words
 * turn: menus and buttons around them keep the interface's direction.
 * Who calls it: every component that sets a story or edition language on its words (the reader,
 * the story page, cards, the editor, the Atlas). What it calls: loadFontsForLanguage()
 * (src/lib/scriptFonts.ts), which fetches the Chinese, Japanese and Korean story fonts the first
 * time a page shows those languages (FONTS-SCRIPTS).
 */

import { loadFontsForLanguage } from './scriptFonts';

/**
 * The languages written right to left, by their primary language subtag: two letters where
 * ISO 639-1 has a code, three letters (ISO 639-3) for the rest, as BCP 47 tags use them.
 * Persian is "fa" (Farsi); Dari is "prs", or "fa-AF" as a region of Persian.
 */
const rightToLeftLanguages: ReadonlySet<string> = new Set([
  'ar', // Arabic
  'arc', // Aramaic
  'arz', // Egyptian Arabic
  'ckb', // Central Kurdish (Sorani)
  'dv', // Dhivehi
  'fa', // Persian (Farsi)
  'glk', // Gilaki
  'he', // Hebrew
  'iw', // Hebrew, the withdrawn code an older source may still use
  'ji', // Yiddish, the withdrawn code an older source may still use
  'lrc', // Northern Luri
  'mzn', // Mazanderani
  'nqo', // N'Ko
  'pnb', // Western Panjabi (Shahmukhi)
  'prs', // Dari
  'ps', // Pashto
  'sd', // Sindhi
  'syr', // Syriac
  'ug', // Uyghur
  'ur', // Urdu
  'yi', // Yiddish
]);

/** The scripts written right to left, for a tag that names its script (for example "ku-Arab"). */
const rightToLeftScripts: ReadonlySet<string> = new Set(['arab', 'hebr', 'syrc', 'thaa', 'nkoo']);

/** Which way a text runs. */
export type TextDirection = 'ltr' | 'rtl';

/**
 * Says which way text in a language runs.
 *
 * @param languageTag - a BCP 47 tag such as "he", "fa-AF", "prs" or "ku-Arab"; null or empty when
 *   the language isn't known
 * @returns "rtl" for a right-to-left language or script, otherwise "ltr" (also when unknown)
 */
export function textDirectionOf(languageTag: string | null | undefined): TextDirection {
  // Step 1: no language means the page's own direction, which is left to right.
  if (languageTag === null || languageTag === undefined || languageTag === '') return 'ltr';
  // Step 2: split the tag ("ku-Arab-IQ" becomes ku, arab, iq); case doesn't matter in BCP 47.
  const subtags = languageTag.toLowerCase().split(/[-_]/);
  // Step 3: a named script decides first, so Kurdish in Arabic letters turns and in Latin doesn't.
  const script = subtags.find((subtag, index) => index > 0 && subtag.length === 4);
  if (script !== undefined) return rightToLeftScripts.has(script) ? 'rtl' : 'ltr';
  // Step 4: otherwise the language itself decides.
  return rightToLeftLanguages.has(subtags[0] ?? '') ? 'rtl' : 'ltr';
}

/** The attributes for an element whose words are in one language. */
export interface LanguageAttributes {
  lang: string | undefined;
  /** Only set for right-to-left text, so left-to-right elements stay as they were. */
  dir: 'rtl' | undefined;
}

/**
 * The lang and dir attributes for an element written in a language: spread them on the element,
 * `<p {...languageAttributes(story.languageCode)}>`.
 *
 * @param languageTag - the BCP 47 tag of the element's words, or null or undefined when unknown
 * @returns lang (the tag, or undefined) and dir ("rtl" only for a right-to-left language)
 */
export function languageAttributes(languageTag: string | null | undefined): LanguageAttributes {
  // Step 1: words in Chinese, Japanese or Korean start their fonts' download (once a page).
  loadFontsForLanguage(languageTag);
  // Step 2: lang stays exactly what the element had before; dir is added only for right-to-left text.
  return {
    lang: languageTag ?? undefined,
    dir: textDirectionOf(languageTag) === 'rtl' ? 'rtl' : undefined,
  };
}
