/**
 * wordDiff: the word-by-word comparison History draws (NEWLOOK-7b, board D20): an earlier
 * version of a chapter against the text as it is now, with the words only the earlier version
 * has struck through ("Removed") and the words only the text of now has underlined ("Added").
 *
 * How it works, in two passes so a long chapter stays quick:
 * 1. The paragraphs of both texts are lined up (a longest common subsequence over whole
 *    paragraphs, which are few). A paragraph found in both is the same.
 * 2. Between two matched paragraphs, the paragraphs left over are paired in order and compared
 *    word by word (the same subsequence over words, which are a few hundred at most per
 *    paragraph); a paragraph with no partner is wholly removed or wholly added.
 * Spaces are kept with the word before them, so the text reads exactly as written.
 *
 * Who calls it: ChapterHistoryPaper. What it calls: nothing (pure functions).
 * Tests: wordDiff.test.ts.
 */

/** One run of words: in both texts, only in the earlier version, or only in the text of now. */
export interface DiffPart {
  kind: 'same' | 'removed' | 'added';
  text: string;
}

/** One paragraph of the comparison. */
export type DiffParagraph = DiffPart[];

/** The whole comparison and its counts ("Added 11 words · Removed 4 words"). */
export interface WordDiff {
  paragraphs: DiffParagraph[];
  addedWords: number;
  removedWords: number;
}

/**
 * Splits a text into paragraphs at blank lines (how the editor's plain text separates them).
 *
 * @param text - the plain text
 * @returns the non-empty paragraphs, trimmed
 */
export function paragraphsOf(text: string): string[] {
  return text
    .split(/\n\s*\n/)
    .map((paragraph) => paragraph.trim())
    .filter((paragraph) => paragraph !== '');
}

/**
 * Splits a paragraph into words, each with the spaces after it.
 *
 * @returns the words ("The ", "lift ", "stopped")
 */
function wordsOf(paragraph: string): string[] {
  return paragraph.match(/\S+\s*/g) ?? [];
}

/**
 * The longest common subsequence table of two lists, read from the end: cell [i][j] is the
 * length of the longest run shared by before[i..] and after[j..].
 *
 * @returns the table, (before.length + 1) rows of (after.length + 1) numbers
 */
function commonTable(before: string[], after: string[], same: SameTest): number[][] {
  const table: number[][] = [];
  for (let row = 0; row <= before.length; row += 1) table.push(new Array(after.length + 1).fill(0));
  for (let row = before.length - 1; row >= 0; row -= 1) {
    for (let column = after.length - 1; column >= 0; column -= 1) {
      const current = table[row] as number[];
      const below = table[row + 1] as number[];
      current[column] = same(before[row] as string, after[column] as string)
        ? (below[column + 1] as number) + 1
        : Math.max(below[column] as number, current[column + 1] as number);
    }
  }
  return table;
}

/** How two items are compared: words ignore the spaces after them. */
type SameTest = (first: string, second: string) => boolean;

/** One step of the walk through the table. */
type Step =
  | { kind: 'same'; before: number; after: number }
  | { kind: 'removed'; before: number }
  | { kind: 'added'; after: number };

/**
 * Whether the walk takes the earlier version's next item as removed: when the text of now has
 * nothing left, or the longest shared run is as long without that item.
 *
 * @param sizes - how many items the earlier version and the text of now have
 */
function takesRemoved(
  table: number[][],
  row: number,
  column: number,
  sizes: [number, number],
): boolean {
  if (column >= sizes[1]) return true;
  if (row >= sizes[0]) return false;
  return (table[row + 1]?.[column] ?? 0) >= (table[row]?.[column + 1] ?? 0);
}

/**
 * Walks the table from the start and lists the steps: same, removed or added.
 *
 * @returns the steps in reading order
 */
function stepsOf(before: string[], after: string[], same: SameTest): Step[] {
  const table = commonTable(before, after, same);
  const steps: Step[] = [];
  let row = 0;
  let column = 0;
  while (row < before.length || column < after.length) {
    const isSame =
      row < before.length &&
      column < after.length &&
      same(before[row] as string, after[column] as string);
    if (isSame) {
      steps.push({ kind: 'same', before: row, after: column });
      row += 1;
      column += 1;
    } else if (takesRemoved(table, row, column, [before.length, after.length])) {
      steps.push({ kind: 'removed', before: row });
      row += 1;
    } else {
      steps.push({ kind: 'added', after: column });
      column += 1;
    }
  }
  return steps;
}

/** Two paragraphs are the same when their words are (spacing aside). */
const sameParagraph: SameTest = (first, second) => first === second;
/** Two words are the same when their letters are; the spaces after them don't count. */
const sameWord: SameTest = (first, second) => first.trimEnd() === second.trimEnd();

/**
 * Adds a run to a paragraph, joining it to the run before when they are of the same kind.
 */
function pushPart(paragraph: DiffParagraph, kind: DiffPart['kind'], text: string) {
  const last = paragraph[paragraph.length - 1];
  if (last !== undefined && last.kind === kind) {
    last.text += text;
    return;
  }
  paragraph.push({ kind, text });
}

/**
 * Compares two paragraphs word by word.
 *
 * @returns the paragraph's runs and how many words each side changed
 */
function diffParagraph(
  before: string,
  after: string,
): { paragraph: DiffParagraph; added: number; removed: number } {
  const beforeWords = wordsOf(before);
  const afterWords = wordsOf(after);
  const paragraph: DiffParagraph = [];
  let added = 0;
  let removed = 0;
  for (const step of stepsOf(beforeWords, afterWords, sameWord)) {
    if (step.kind === 'same') pushPart(paragraph, 'same', afterWords[step.after] as string);
    if (step.kind === 'removed') {
      pushPart(paragraph, 'removed', beforeWords[step.before] as string);
      removed += 1;
    }
    if (step.kind === 'added') {
      pushPart(paragraph, 'added', afterWords[step.after] as string);
      added += 1;
    }
  }
  return { paragraph, added, removed };
}

/** The paragraphs left over between two matched ones, waiting to be paired. */
interface Leftovers {
  before: string[];
  after: string[];
}

/**
 * Pairs the leftover paragraphs in order and adds them to the comparison.
 */
function flushLeftovers(leftovers: Leftovers, result: WordDiff) {
  const pairs = Math.max(leftovers.before.length, leftovers.after.length);
  for (let index = 0; index < pairs; index += 1) {
    const compared = diffParagraph(leftovers.before[index] ?? '', leftovers.after[index] ?? '');
    result.paragraphs.push(compared.paragraph);
    result.addedWords += compared.added;
    result.removedWords += compared.removed;
  }
  leftovers.before = [];
  leftovers.after = [];
}

/**
 * Compares an earlier version with the text of now.
 *
 * @param beforeText - the earlier version's plain text, paragraphs separated by blank lines
 * @param afterText - the text as it is now, the same way
 * @returns the paragraphs with their runs, and the added and removed word counts
 */
export function wordDiff(beforeText: string, afterText: string): WordDiff {
  const before = paragraphsOf(beforeText);
  const after = paragraphsOf(afterText);
  const result: WordDiff = { paragraphs: [], addedWords: 0, removedWords: 0 };
  const leftovers: Leftovers = { before: [], after: [] };
  for (const step of stepsOf(before, after, sameParagraph)) {
    if (step.kind === 'removed') leftovers.before.push(before[step.before] as string);
    if (step.kind === 'added') leftovers.after.push(after[step.after] as string);
    if (step.kind === 'same') {
      flushLeftovers(leftovers, result);
      result.paragraphs.push([{ kind: 'same', text: after[step.after] as string }]);
    }
  }
  flushLeftovers(leftovers, result);
  return result;
}
