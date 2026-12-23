/**
 * talkLines: reads the lines of the Together page's own blocks (S1-E11-95), which staff type in the
 * page editor's plain text boxes:
 *   try_comments  talk_lines             "# a line of the story", with "| open" for the one shown
 *                                        first, and under it its comments: "name | words", or
 *                                        "> name | words" for the writer's own answer
 *   two_lists     left_lines, right_lines  "title | the line under it"
 *                 left_link, right_link    "words | /address", a page of ours
 * landing_together_problems() checks the same formats before publishing. A line in the wrong
 * format is left out here, so a draft's preview never breaks.
 * Who calls it: TryCommentsBlock, TwoListsBlock and server/landing-words.ts. What it calls:
 * planLines and parseMoreLinks.
 */
import { parseMoreLinks, type MoreLink } from './moreLinkLines';
import { planLines } from './planBlocks';

/** One comment on a line. */
export interface LineComment {
  name: string;
  words: string;
  /** True for the story's writer, whose bubble stands on the other side. */
  isWriter: boolean;
}

/** One line of the story with what readers said about it. */
export interface TalkedLine {
  words: string;
  /** True for the line the page opens on. */
  isOpen: boolean;
  comments: LineComment[];
}

/** What stands before a line of the story, and before the writer's answer. */
const storyMark = '#';
const writerMark = '>';

/**
 * Splits a line at its first "|".
 *
 * @param line - one trimmed line
 * @returns the two parts, trimmed; the second is empty without a "|"
 */
function halvesOf(line: string): [string, string] {
  const [start = '', ...rest] = line.split('|');
  return [start.trim(), rest.join('|').trim()];
}

/**
 * Reads one comment.
 *
 * @param line - "name | words" or "> name | words"
 * @returns the comment, or null when a part is missing
 */
function commentOf(line: string): LineComment | null {
  const isWriter = line.startsWith(writerMark);
  const [name, words] = halvesOf(isWriter ? line.slice(writerMark.length) : line);
  return name === '' || words === '' ? null : { name, words, isWriter };
}

/**
 * Reads the story's lines and their comments.
 *
 * @param words - the talk_lines field
 * @returns the lines in order; a comment before the first line is left out
 */
export function parseTalkLines(words: string): TalkedLine[] {
  const lines: TalkedLine[] = [];
  for (const line of planLines(words)) {
    // Step 1: a line of the story starts a new conversation.
    if (line.startsWith(storyMark)) {
      const [story, mark] = halvesOf(line.slice(storyMark.length));
      if (story !== '') lines.push({ words: story, isOpen: mark === 'open', comments: [] });
      continue;
    }
    // Step 2: anything else is a comment on the line above it.
    const comment = commentOf(line);
    if (comment !== null) lines.at(-1)?.comments.push(comment);
  }
  return lines;
}

/**
 * The place of the line shown first.
 *
 * @param lines - the lines in order
 * @returns the marked one's place, or 0 when none is marked
 */
export function firstTalkedLineOf(lines: readonly TalkedLine[]): number {
  return Math.max(
    0,
    lines.findIndex((line) => line.isOpen),
  );
}

/** One row of a list: its title and the line under it. */
export interface ListRow {
  title: string;
  words: string;
}

/**
 * Reads a list's rows.
 *
 * @param words - the left_lines or right_lines field
 * @returns the rows in order, those without a title left out
 */
export function parseListRows(words: string): ListRow[] {
  return planLines(words)
    .map(halvesOf)
    .map(([title, under]) => ({ title, words: under }))
    .filter((row) => row.title !== '');
}

/**
 * Reads the link under a list.
 *
 * @param words - the left_link or right_link field, "words | /address"
 * @returns the link, or undefined when it doesn't lead to a page of ours
 */
export function parseListLink(words: string): MoreLink | undefined {
  const [name, address] = halvesOf(words);
  return parseMoreLinks(`${name} | | ${address}`)[0];
}
