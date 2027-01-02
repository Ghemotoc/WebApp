/**
 * picks: adding a paragraph to the writer's picks and taking it out (S1-E11-114).
 * Who calls it: GuessGamePage and ParagraphPicker. What it calls: nothing.
 */
import { pickLimit, type GuessGameParagraph } from '../api/guessGame';

/**
 * Whether two paragraphs are the same one.
 *
 * @returns true when the chapter and the fingerprint match
 */
export function isSameParagraph(one: GuessGameParagraph, other: GuessGameParagraph): boolean {
  return one.chapterCode === other.chapterCode && one.paragraphKey === other.paragraphKey;
}

/**
 * Picks a paragraph, or unpicks it when it is already picked.
 *
 * @param picks - the picks now
 * @param paragraph - the one pressed
 * @returns the new picks; the same ones when three others are already picked
 */
export function togglePick(
  picks: GuessGameParagraph[],
  paragraph: GuessGameParagraph,
): GuessGameParagraph[] {
  if (picks.some((pick) => isSameParagraph(pick, paragraph)))
    return picks.filter((pick) => !isSameParagraph(pick, paragraph));
  return picks.length >= pickLimit ? picks : [...picks, paragraph];
}
