/**
 * The line under the Publish chapter dialog's heading: "Between floors · 1,240 words · Young
 * Adult" (board D06, user story 5.6; NEWLOOK-7b).
 *
 * Who calls it: ChapterEditorPage, for the Sheet's subtitle, with the words already formatted for
 * the interface's language and the story's rating in words. What it calls: nothing. Kept apart
 * from the component so it can be tested on its own.
 */

/** What the line is made of. */
export interface PublishLineParts {
  /** The chapter's title as typed; spaces alone count as no title. */
  title: string;
  /** "1,240 words", already in the interface's language. */
  words: string;
  /** "Young Adult": the story's rating in words, or null while the story loads. */
  rating: string | null;
}

/**
 * Builds the line: the title, the words and the rating, joined by middots; a part that is
 * missing (no title yet, the rating still loading) is left out rather than shown empty.
 *
 * @param parts - the title, the words and the rating
 * @returns the line
 */
export function publishChapterLine(parts: PublishLineParts): string {
  const pieces = [parts.title.trim(), parts.words, parts.rating ?? ''];
  return pieces.filter((piece) => piece !== '').join(' · ');
}
