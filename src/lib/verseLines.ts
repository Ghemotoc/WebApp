/**
 * verseLines: a passage of a poem as lines and stanzas (story S1-E5-20; Robert, 23 Dec 2026: "whenever
 * you're getting out poems, make sure they look like that").
 *
 * A passage taken out of a chapter carries its shape in its line breaks: one line of the poem on each
 * line, an empty line between two stanzas. Prose has no line break. The database
 * (passage_with_lines()) and the reader's selection (features/sharing/lib/quoteSelection.ts) make
 * passages that way; nothing here guesses from the length of a line.
 * Who calls it: PassageLines (src/components/ui/), the quote card (features/sharing/lib/quoteCard.ts)
 * and the forum quote (features/sharing/lib/passageThread.ts). What it calls: nothing.
 */

/** Spaces in one indent step, as the poem editor stores them (four non-breaking spaces). */
const SPACES_PER_STEP = 4;

/** The most indent steps a line can have, as in the reader (`tmc-poem-indent-1` to `-4`). */
const MOST_STEPS = 4;

/** One line of a poem. */
export interface VerseLine {
  /** The words, without the spaces the line starts with. */
  words: string;
  /** How far the line is set in: 0 to 4 steps. */
  indentSteps: number;
}

/**
 * Whether a passage is verse.
 *
 * @param passage - the passage
 * @returns true when it has a line break
 */
export function isVerse(passage: string): boolean {
  return passage.trim().includes('\n');
}

/**
 * Reads one line: its words and its indent.
 *
 * @param line - the line as stored; an indent is written in non-breaking spaces
 * @returns the words and the steps (any indent counts as at least one)
 */
function readLine(line: string): VerseLine {
  const indent = /^\u00a0+/.exec(line)?.[0].length ?? 0;
  return {
    words: line.trim(),
    indentSteps: Math.min(MOST_STEPS, Math.ceil(indent / SPACES_PER_STEP)),
  };
}

/**
 * Splits a passage into stanzas and their lines.
 *
 * @param passage - the passage
 * @returns the stanzas in order; prose is one stanza of one line
 */
export function stanzasOf(passage: string): VerseLine[][] {
  return passage
    .split(/\n\s*\n/)
    .map((stanza) =>
      stanza
        .split('\n')
        .map(readLine)
        .filter((line) => line.words !== ''),
    )
    .filter((stanza) => stanza.length > 0);
}
