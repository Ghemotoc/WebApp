/**
 * signatureLines: reads the line-by-line fields of the landing pages' signature sections and
 * heroes (bundle LANDING-FIX-1b; doc tab "Layout: one look per page", approved by Robert,
 * 14 Dec 2026).
 *
 * Why plain lines: staff edit these blocks in the landing page editor's ordinary text boxes, so
 * the counters, limits and side-by-side languages work as for every other block (the same choice
 * as the Plans page, lib/planBlocks.ts). The format is the one landing_signature_problems()
 * checks before publishing (…101133_landing_fix_1b_one_look_per_page.sql):
 *   hero "facts" and noticeboard "facts": one fact a line, "Bold start | the rest" (the bold
 *                                         start is optional: a line without "|" is all plain).
 *   noticeboard "forums" and "spaces":    one pin a line, "Title | the line under it".
 * Who calls it: LandingHero (HeroFacts), NoticeboardBlock and ThreeWaysBlock. What it calls:
 * planLines() from planBlocks.ts, so every block reads lines the same way.
 */
import { planLines } from './planBlocks';

/** One line split at its first "|": the start (bold, or a pin's title) and the rest. */
export interface SignatureLine {
  start: string;
  rest: string;
}

/**
 * Splits one line at its first "|". A line without one is all "rest" for a fact, and all
 * "start" for a pin, which the caller decides.
 *
 * @param line - one trimmed line
 * @returns the two parts, trimmed, or null when the line has no "|"
 */
function splitAtBar(line: string): SignatureLine | null {
  const bar = line.indexOf('|');
  if (bar === -1) return null;
  return { start: line.slice(0, bar).trim(), rest: line.slice(bar + 1).trim() };
}

/**
 * Reads facts: "Bold start | the rest", or a plain line.
 *
 * @param words - the field's words
 * @returns the facts in order; a plain line has an empty start
 */
export function parseFacts(words: string): SignatureLine[] {
  return planLines(words).map((line) => splitAtBar(line) ?? { start: '', rest: line });
}

/**
 * Reads pins: "Title | the line under it". A line without "|" is a title alone; a line with an
 * empty title is skipped, so the preview never draws an empty pin.
 *
 * @param words - the field's words
 * @returns the pins in order
 */
export function parsePins(words: string): SignatureLine[] {
  return planLines(words)
    .map((line) => splitAtBar(line) ?? { start: line, rest: '' })
    .filter((pin) => pin.start !== '');
}

/**
 * Splits a sheet's small line at its last middot, so its two parts can stand at the two ends
 * ("Notes · 23:14"; S1-E11-93). A line without one stays whole at the start.
 *
 * @param words - the field's words
 * @returns the start and the end, the end empty when there is no middot
 */
export function splitMeta(words: string): [string, string] {
  const at = words.lastIndexOf(' · ');
  if (at === -1) return [words, ''];
  return [words.slice(0, at), words.slice(at + 3)];
}

/**
 * Splits a passage around the words a reader highlighted, so the published chapter can mark
 * them (board A10d's third step). When the highlight isn't in the passage, nothing is marked.
 *
 * @param passage - the paragraph
 * @param highlight - the words to mark, or empty
 * @returns the text before, the marked words and the text after
 */
export function splitHighlight(
  passage: string,
  highlight: string,
): { before: string; marked: string; after: string } {
  const wanted = highlight.trim();
  const at = wanted === '' ? -1 : passage.indexOf(wanted);
  if (at === -1) return { before: passage, marked: '', after: '' };
  return {
    before: passage.slice(0, at),
    marked: wanted,
    after: passage.slice(at + wanted.length),
  };
}
