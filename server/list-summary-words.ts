/**
 * Small rules for the sentence under a list page in Google (S1-E18-53; Leo, SEO, 1 January 2027):
 * a word that already starts the line isn't said again, a sentence starts with a capital, and the
 * newest titles are in the language of the page.
 *
 * Who calls it: listPageDescription() in server/list-page-head.ts.
 * What it calls: nothing.
 */

/** One story as the summary needs it. */
export interface SummaryStory {
  title: string;
  /** The language the story is written in ("en", "ru"); missing when the database didn't say. */
  languageCode?: string;
}

/**
 * Splits a list of words into its parts.
 *
 * @param list - the words as a locale file writes them ("poems, verse and poetry")
 * @param and - the language's word before the last part ("and")
 * @returns the parts ("poems", "verse", "poetry")
 */
function partsOf(list: string, and: string): string[] {
  const lastAnd = list.lastIndexOf(` ${and} `);
  if (lastAnd === -1) return list.split(', ');
  return [...list.slice(0, lastAnd).split(', '), list.slice(lastAnd + and.length + 2)];
}

/**
 * Whether a name already says some words, as whole words: "Short stories" says "stories" and
 * "short stories", but "Kurzgeschichten" doesn't say "Geschichten".
 *
 * @param name - the words at the start of the line
 * @param words - the words to look for
 * @param language - the page's language, for its small letters
 * @returns true when the name holds them
 */
function saysWords(name: string, words: string, language: string): boolean {
  /** Small letters with one space around each word, so only whole words match. */
  const plain = (text: string): string =>
    ` ${text
      .toLocaleLowerCase(language)
      .split(/[^\p{L}\p{N}]+/u)
      .join(' ')
      .trim()} `;
  return plain(name).includes(plain(words));
}

/**
 * The search words of a page without the ones that its name already says.
 *
 * @param list - the words ("stories, short stories, novellas, novels and books")
 * @param line - what stands before them: the page's name, its language and that language's "and"
 * @returns "novellas, novels and books" after "Short stories"; the list as it is when the name says
 *   none of them, or all of them, because the sentence needs at least one
 */
export function wordsNotYetSaid(
  list: string,
  line: { name: string; language: string; and: string },
): string {
  const parts = partsOf(list, line.and);
  const left = parts.filter((part) => !saysWords(line.name, part, line.language));
  const last = left.at(-1);
  if (left.length === parts.length || last === undefined) return list;
  if (left.length === 1) return last;
  return `${left.slice(0, -1).join(', ')} ${line.and} ${last}`;
}

/**
 * Puts the search words into a sentence, with a capital when they start a new one. The French
 * sentence for a saved search does: "… sur {{productName}}. Poèmes, vers…".
 *
 * @param sentence - the sentence with {{forms}} where the words go
 * @param words - the words
 * @param language - the page's language, for its capitals
 * @returns the sentence with the words in it
 */
export function withFormWords(sentence: string, words: string, language: string): string {
  const capitalized = words.charAt(0).toLocaleUpperCase(language) + words.slice(1);
  return sentence
    .replaceAll('. {{forms}}', () => `. ${capitalized}`)
    .replaceAll('{{forms}}', () => words);
}

/**
 * The titles that may stand in a page's summary: only those of stories in the page's language.
 *
 * @param stories - the newest stories, newest first
 * @param language - the page's language ("en")
 * @returns their titles, in the same order; none when no story is in that language
 */
export function titlesInLanguage(stories: readonly SummaryStory[], language: string): string[] {
  return stories.filter((story) => story.languageCode === language).map((story) => story.title);
}
