/**
 * Loads the story fonts for Chinese, Japanese and Korean the first time a page needs them
 * (FONTS-SCRIPTS; Robert, 18 Dec 2026).
 *
 * Why: src/styles/cjk-fonts.css names about four hundred font slices, far too much to put in the
 * stylesheet every page waits for. Every element that holds a story's words gets its language
 * from languageAttributes() (src/lib/text-direction.ts), so that one place calls
 * loadFontsForLanguage(); the first Chinese, Japanese or Korean words on a page start the
 * stylesheet's download, and every later call does nothing.
 * Who calls it: languageAttributes(). What it calls: a dynamic import of cjk-fonts.css, which
 * Vite turns into a separate stylesheet file.
 */

/**
 * Chinese, Classical Chinese, Mandarin, Cantonese, Japanese and Korean, by primary subtag (two
 * letters, or three where a source uses ISO 639-2 or 639-3), unless a later subtag names another
 * script ("ko-Latn" is Korean in Latin letters). One pattern, because this file sits in the first
 * download every page needs (the bundle budget in scripts/check-bundle-size.ts).
 */
const cjkLanguage = /^(zh|zho|chi|lzh|cmn|yue|ja|jpn|ko|kor)(-(?![a-z]{4}\b)|-han[ist]\b|$)/i;

/** A named Han, kana or Hangul script (ISO 15924), whatever the language: "vi-Hani". */
const cjkScript = /-(han[ist]|jpan|hira|kana|kore|hang)\b/i;

/**
 * Whether words in a language need the Chinese, Japanese and Korean story fonts.
 *
 * @param languageTag - a BCP 47 tag such as "zh", "zh-Hant", "lzh" or "ja"; null or empty when
 *   the language isn't known
 * @returns true for a language or script written in Chinese characters, kana or Hangul
 */
export function needsCjkFonts(languageTag: string | null | undefined): boolean {
  // A named script decides first; otherwise the language itself does.
  const tag = languageTag ?? '';
  return cjkScript.test(tag) || cjkLanguage.test(tag);
}

/** True once the stylesheet is on its way, so a page asks for it once. */
let cjkFontsRequested = false;

/**
 * Starts loading the Chinese, Japanese and Korean story fonts when a language needs them. Safe to
 * call on every render: after the first request it does nothing.
 *
 * Errors: when the stylesheet can't be fetched (offline, a new release replaced the file), the
 * words still show in the device's own font; the next element in that language asks again.
 *
 * @param languageTag - the BCP 47 tag of the words about to be shown
 */
export function loadFontsForLanguage(languageTag: string | null | undefined): void {
  // Step 1: only languages that need the fonts, and only once per page.
  if (cjkFontsRequested || !needsCjkFonts(languageTag)) return;
  cjkFontsRequested = true;
  // Step 2: fetch the stylesheet; on failure say so and let a later call try again.
  import('@/styles/cjk-fonts.css').catch((error: unknown) => {
    cjkFontsRequested = false;
    console.warn('The Chinese, Japanese and Korean story fonts did not load.', error);
  });
}
