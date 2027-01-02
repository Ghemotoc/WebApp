/**
 * dictionaryWord: whether the chosen words are one word the dictionary can be asked about
 * (story S1-E4-18a; board B30). Who uses it: SelectionComment. It calls nothing.
 */

/** Languages with a dictionary today: English, under either code, with or without a region. */
const dictionaryLanguage = /^(en|eng)(-|$)/i;

/** A single run of letters, with an apostrophe or hyphen inside it, and punctuation around it. */
const oneWord = /^[^\p{L}\p{N}\s]*(\p{L}[\p{L}\p{M}'’-]*)[^\p{L}\p{N}\s]*$/u;

/**
 * The one word to look up, or null when the bar should stay as it is.
 *
 * @param chosenText - the words the reader chose
 * @param storyLanguage - the language of the chapter's text, from its lang attribute
 * @returns the word without the punctuation at its ends, or null for two words or more, a number,
 *   or a story in a language without a dictionary
 */
export function dictionaryWordOf(chosenText: string, storyLanguage: string | null): string | null {
  if (storyLanguage === null || !dictionaryLanguage.test(storyLanguage)) return null;
  const word = oneWord.exec(chosenText.trim())?.[1]?.replace(/['’-]+$/, '') ?? null;
  return word === null || word.length > 60 ? null : word;
}
