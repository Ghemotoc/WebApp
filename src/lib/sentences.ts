/**
 * Splits a line of words into its sentences, for headlines that show each sentence on its own
 * line (the home page's hero since canvas Version 57, Robert, 11 Dec 2026, 17:18 UTC: "Read more. /
 * Write more. / Talk about it.").
 * Who calls it: HeadlineLines (src/features/website/components/HeadlineLines.tsx). It calls nothing.
 */

/** One sentence and a key that stays apart even when a sentence repeats ("More. More."). */
export interface Sentence {
  text: string;
  key: string;
}

/**
 * The sentences of a line, split after a full stop, question mark or exclamation mark that a
 * space follows ("Read more. Write more." → "Read more.", "Write more."). A line with no such
 * mark is one sentence, commas and all.
 *
 * @param line - the line
 * @returns the sentences, at least one, each with a key made of its place and words
 */
export function sentencesOf(line: string): Sentence[] {
  // Split only where a sentence mark is followed by a space, so "3.5" or "e.g." mid-word stays whole.
  const texts = line
    .trim()
    .split(/(?<=[.!?])\s+/u)
    .filter((text) => text !== '');
  const sentences = texts.length === 0 ? [line] : texts;
  return sentences.map((text, place) => ({ text, key: `${place}:${text}` }));
}
