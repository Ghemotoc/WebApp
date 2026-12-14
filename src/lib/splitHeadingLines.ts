/**
 * Split-heading lines: breaks a section heading that sits in its own column into balanced lines of
 * at most three words (SPLIT-HEADINGS; DESIGN canvas Version 107).
 *
 * The rule (Robert, 14 Dec 2026, 09:05 and 09:08 UTC, comments on the canvas): "3 words max per line -
 * make it a rule site-wide for headings like these", for a heading in a split layout only (a heading
 * column beside a FAQ, a form or another widget). Full-width headings and hero titles keep their own
 * rules. Four to six words make two lines, seven to nine three, and so on; the later lines take the
 * extra word, so "Before you write to us" reads "Before you / write to us", as the canvas draws it.
 *
 * Who calls it: SplitHeadingWords (src/components/ui/SplitHeadingWords.tsx). It calls nothing.
 */

/** The most words one line of a split heading may hold (Robert, 14 Dec 2026, 09:05 UTC). */
export const splitHeadingWordsPerLine = 3;

/**
 * Breaks heading words into balanced lines of at most three words.
 *
 * @param heading - the heading's words as written (from the CMS or a locale file)
 * @returns the lines, in order; one line when the heading has three words or fewer, none when empty
 */
export function splitHeadingLines(heading: string): string[] {
  // Step 1: the words, with runs of spaces and line breaks treated as one space.
  const words = heading
    .trim()
    .split(/\s+/)
    .filter((word) => word !== '');
  if (words.length <= splitHeadingWordsPerLine) return words.length === 0 ? [] : [words.join(' ')];
  // Step 2: as few lines as the three-word limit allows.
  const lineCount = Math.ceil(words.length / splitHeadingWordsPerLine);
  // Step 3: each line takes its fair share of the words still left, rounded down, so the
  // extra words fall to the later lines (5 words = 2 + 3, 7 words = 2 + 2 + 3).
  const lines: string[] = [];
  let next = 0;
  for (let line = 0; line < lineCount; line += 1) {
    const take = Math.floor((words.length - next) / (lineCount - line));
    lines.push(words.slice(next, next + take).join(' '));
    next += take;
  }
  return lines;
}
