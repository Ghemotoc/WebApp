/**
 * readingSample: reads the lines of the Read page's own blocks (S1-E11-94), which staff type in the
 * page editor's plain text boxes:
 *   try_reader          passage_lines  one line of the passage a line
 *   classics_languages  classic_lines  "language code | its own name | first words | book, author",
 *                                      with "| open" for the one shown first
 * landing_reading_sample_problems() checks the same formats before publishing. A line in the wrong
 * format is left out here, so a draft's preview never breaks.
 * Who calls it: ClassicsLanguagesBlock and server/landing-words.ts. What it calls: planLines.
 */
import { planLines } from './planBlocks';

/** The first words of a classic in the language it was written in. */
export interface ClassicOpening {
  /** The language's BCP 47 code, for the lang attribute. */
  code: string;
  /** The language's name in that language ("Français"). */
  name: string;
  words: string;
  /** The book and its author. */
  book: string;
  /** True for the one the page opens on. */
  isOpen: boolean;
}

/**
 * Reads the classics' first words.
 *
 * @param words - the classic_lines field
 * @returns the openings in order
 */
export function parseClassicOpenings(words: string): ClassicOpening[] {
  return planLines(words)
    .map((line) => {
      const parts = line.split('|').map((part) => part.trim());
      const [code = '', name = '', opening = '', book = '', mark = ''] = parts;
      return { code, name, words: opening, book, isOpen: mark === 'open' };
    })
    .filter((opening) => opening.words !== '');
}

/**
 * The place of the opening shown first.
 *
 * @param openings - the openings in order
 * @returns the marked one's place, or 0 when none is marked
 */
export function firstOpeningOf(openings: readonly ClassicOpening[]): number {
  return Math.max(
    0,
    openings.findIndex((opening) => opening.isOpen),
  );
}
