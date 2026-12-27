/**
 * Puts one line that holds Arabic, Hebrew or another right-to-left script in the order the eye
 * sees it (story S1-E5-31; Bella's font rules of 26 December 2026).
 *
 * A browser does this by itself; the PDF library draws every piece from left to right in the order
 * it gets them. So the line is cut where the direction, the font or the look changes, the pieces
 * are put in seen order (the Unicode bidirectional rules, worked out by bidi-js), and brackets are
 * turned round. The letters inside an Arabic word keep their order: the font's own shaping joins
 * and turns them.
 * Who calls it: measuredLines.ts. What it calls: bidi-js and splitByFont().
 */
import bidiFactory from 'bidi-js';

import { splitByFont, type PdfFontName, type TextInFont } from './pdfFonts';

/** One piece of a line, and which of the paragraph's runs its look comes from. */
export interface LinePiece extends TextInFont {
  runIndex: number;
}

/** Letters of one direction and one look, in the order they are written. */
interface LineGroup {
  level: number;
  runIndex: number;
  text: string;
}

const bidi = bidiFactory();

/** Letters of the scripts that run from right to left. The font's shaping turns them by itself. */
const rightToLeftLetter = /[\p{Script=Arabic}\p{Script=Hebrew}\p{Script=Thaana}\p{Script=Syriac}]/u;
/** Arabic, Persian and Urdu digits, which the shaping turns too although they read from left to right. */
const turnedDigits = /[\u0660-\u0669\u06f0-\u06f9]/;

/** Whether some text holds a right-to-left letter. */
export function hasRightToLeftLetter(text: string): boolean {
  return rightToLeftLetter.test(text);
}

/** The letters of a text in the other order. */
function reversed(text: string): string {
  return [...text].reverse().join('');
}

/** Cuts the line where the direction or the look changes. */
function groupsOf(line: string, levels: Uint8Array, runIndexes: number[]): LineGroup[] {
  const groups: LineGroup[] = [];
  for (let index = 0; index < line.length; index += 1) {
    const level = levels[index] ?? 0;
    const runIndex = runIndexes[index] ?? 0;
    const last = groups.at(-1);
    const letter = line.charAt(index);
    if (last?.level === level && last.runIndex === runIndex) last.text += letter;
    else groups.push({ level, runIndex, text: letter });
  }
  return groups;
}

/** Turns round every stretch of groups at or above one level. */
function turnLevel(groups: LineGroup[], level: number): LineGroup[] {
  const turned: LineGroup[] = [];
  let stretch: LineGroup[] = [];
  for (const group of groups) {
    if (group.level >= level) {
      stretch.push(group);
      continue;
    }
    turned.push(...stretch.reverse(), group);
    stretch = [];
  }
  return [...turned, ...stretch.reverse()];
}

/** The groups as the eye meets them from left to right (rule L2 of the bidirectional rules). */
function inSeenOrder(groups: LineGroup[]): LineGroup[] {
  const highest = Math.max(0, ...groups.map((group) => group.level));
  let ordered = groups;
  for (let level = highest; level >= 1; level -= 1) ordered = turnLevel(ordered, level);
  return ordered;
}

/** One right-to-left group: its fonts from the right, its brackets turned round. */
function rightToLeftPieces(group: LineGroup, mainFont: PdfFontName): TextInFont[] {
  const pieces = splitByFont(group.text, mainFont).map((piece) => {
    const mirrored = [...piece.text]
      .map((letter) => bidi.getMirroredCharacter(letter) ?? letter)
      .join('');
    // Signs alone aren't turned by the shaping, so they are turned here.
    const text = hasRightToLeftLetter(mirrored) ? mirrored : reversed(mirrored);
    return { ...piece, text };
  });
  return pieces.reverse();
}

/** One left-to-right group. */
function leftToRightPieces(group: LineGroup, mainFont: PdfFontName): TextInFont[] {
  return splitByFont(group.text, mainFont).map((piece) =>
    // Turned once here and once by the shaping, the digits stand right again.
    turnedDigits.test(piece.text) ? { ...piece, text: reversed(piece.text) } : piece,
  );
}

/**
 * One line in seen order.
 *
 * @param line - the line's letters in written order, without a space at its ends
 * @param runIndexes - for each letter (UTF-16 unit), the run its look comes from
 * @param isRightToLeft - which way the paragraph runs
 * @param mainFont - the font of most of the book
 * @returns the pieces from left to right
 */
export function lineInSeenOrder(
  line: string,
  runIndexes: number[],
  isRightToLeft: boolean,
  mainFont: PdfFontName,
): LinePiece[] {
  const { levels } = bidi.getEmbeddingLevels(line, isRightToLeft ? 'rtl' : 'ltr');
  return inSeenOrder(groupsOf(line, levels, runIndexes)).flatMap((group) => {
    const pieces =
      group.level % 2 === 1
        ? rightToLeftPieces(group, mainFont)
        : leftToRightPieces(group, mainFont);
    return pieces.map((piece) => ({ ...piece, runIndex: group.runIndex }));
  });
}
