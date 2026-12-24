/**
 * Puts a heading's or a list's words inside a sentence ("Writes mystery", "Next: cover"), where most
 * languages write them small. German writes every noun with a capital, so its words stay as they are
 * (S1-E18-05).
 *
 * Who calls it: the story footer's sentence (src/lib/story-statement.ts), the writer's lines, the
 * recipe, the step wizard, the editor and the Atlas. What it calls: nothing.
 */

/** Tells whether a language writes its nouns with a capital in the middle of a sentence. */
function keepsCapitals(language: string): boolean {
  return language === 'de' || language.startsWith('de-');
}

/**
 * Words as they stand inside a sentence, all of them small.
 *
 * @param words - for example a genre's name ("Mystery")
 * @param language - the language of the words
 * @returns "mystery", or the words unchanged in German
 */
export function wordsInSentence(words: string, language: string): string {
  return keepsCapitals(language) ? words : words.toLocaleLowerCase(language);
}

/**
 * A heading as it stands inside a sentence: only its first letter becomes small.
 *
 * @param heading - for example a chapter's heading ("Chapter 14")
 * @param language - the language of the heading
 * @returns "chapter 14", or the heading unchanged in German
 */
export function headingInSentence(heading: string, language: string): string {
  if (keepsCapitals(language)) return heading;
  return heading.charAt(0).toLocaleLowerCase(language) + heading.slice(1);
}
