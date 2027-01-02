/**
 * long-words: finds the words that are too long for a headline's biggest size (S1-E20-29). A word
 * never breaks at a syllable in a headline, so a word wider than its column would be cut in two
 * ("Willkomme" and "n"). Counting letters needs no measuring, so the first HTML is right already.
 *
 * Who calls it: CoverWallHero (About), SignInPage (Log in) and JoinHeroWithBubbles (Join).
 * What it calls: nothing.
 */

/**
 * Whether a text holds a word of at least so many letters; marks such as "." don't count.
 *
 * @param text - the headline or a part of it
 * @param letters - the number of letters from which a word is too long there
 * @returns true when one word is that long
 */
export function hasWordOf(text: string, letters: number): boolean {
  return text.split(/[\s-]+/).some((word) => word.replace(/[^\p{L}]/gu, '').length >= letters);
}
