/**
 * The language a shared link asks its preview for (story S1-E18-35; Robert, 24 Dec 2026: "The link
 * previews also need to be localised and translated").
 *
 * A chat app fetches one preview for everybody in the chat and doesn't say who reads what, so the
 * link carries the language of the person who shares it: "…/s/my-story?lang=sv". The language is one
 * of ten and says nothing about who shared (S1-E4-05: no identifier, no tracking code). It words the
 * preview only: whoever opens the link reads the site in their own language, and nothing is saved.
 * An English link stays plain: without a language the preview takes the story's own, so somebody who
 * uses the site in English still shares a Romanian story with a Romanian preview.
 * Who calls it: every share and copy-link button; server/preview-language.ts reads the parameter
 * back. What it calls: nothing.
 */

/** The name of the address parameter. */
export const LINK_LANGUAGE_PARAMETER = 'lang';

/**
 * Adds the sharer's language to a link.
 *
 * @param link - a full link with no query ("https://example.com/s/my-story")
 * @param language - the language the sharer uses the site in; the page's own by default
 * @returns the link with "?lang=sv", or as it is in English
 */
export function linkInLanguage(
  link: string,
  language: string = document.documentElement.lang,
): string {
  return language === 'en' || language === ''
    ? link
    : `${link}?${LINK_LANGUAGE_PARAMETER}=${language}`;
}
