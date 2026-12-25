/**
 * actNames: what an act is called on the screen (story S1-E17-36).
 *
 * A new plan starts with three acts the database names "Act I" to "Act III" in English
 * (make_story_plan()). Until the writer renames one it has no name of its own, so the screen shows
 * its number in the writer's language ("Act 1", "Actul 1") and never "Act 1 · Act I".
 * Who calls it: BoardColumnSection, ChapterPlanBasics, PovLanesTable and the plan's Word and PDF
 * files (planForWord.ts). What it calls: nothing.
 */

/** The names a new plan's acts start with. */
const startingNames: ReadonlySet<string> = new Set(['Act I', 'Act II', 'Act III']);

/**
 * Says whether the writer gave an act a name of their own.
 *
 * @param name - the act's stored name
 * @returns false while the act still has the name a new plan starts with
 */
export function hasOwnActName(name: string): boolean {
  return !startingNames.has(name.trim());
}

/**
 * An act's name on the screen: the writer's own, or "Act 2" in their language while it has none.
 *
 * @param name - the act's stored name
 * @param number - its place among the acts, from 1
 * @param translate - the atlas texts' translate function
 * @returns the name to show
 */
export function shownActName(
  name: string,
  number: number,
  translate: (key: string, values: { number: number }) => string,
): string {
  return hasOwnActName(name) ? name : translate('storyline.board.actNumber', { number });
}
