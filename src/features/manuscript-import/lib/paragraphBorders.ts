/**
 * Finds the line between two scenes in the borders of paragraphs (follow-up of story S1-E3-32).
 *
 * When a writer types "---" and presses Enter, Word and LibreOffice take the signs away and draw a
 * border under the paragraph above. An .rtf or .odt file holds only that border. The rules are the
 * same as for Word files (borderLines.ts): a line under a heading is decoration, a paragraph with
 * more than one border is a box or a quote, and neighbors with the same line share it.
 * Who calls it: flatText.ts, and the readers of .rtf and .odt files for the types. What it calls:
 * nothing.
 */

/** The four sides of a paragraph. */
export const BORDER_SIDES = ['top', 'bottom', 'left', 'right'] as const;

/** One side of a paragraph. */
export type BorderSide = (typeof BORDER_SIDES)[number];

/** How the border on each side looks, in the file's own words, or '' for none. */
export type ParagraphBorders = Readonly<Record<BorderSide, string>>;

/** A paragraph without borders. */
export const noBorders: ParagraphBorders = { top: '', bottom: '', left: '', right: '' };

/** The styles for a book's title, whose line is decoration like a heading's. */
export const TITLE_NAME = /^(?:title|subtitle)$/i;

/**
 * Whether a paragraph has any border.
 *
 * @param borders - its borders
 * @returns true for a line on at least one side
 */
export function hasBorder(borders: ParagraphBorders): boolean {
  return BORDER_SIDES.some((side) => borders[side] !== '');
}

/** The one side a paragraph has a line on, or null for no line or a box. */
function lineSideOf(borders: ParagraphBorders): 'top' | 'bottom' | null {
  const sides = BORDER_SIDES.filter((side) => borders[side] !== '');
  const [side] = sides;
  if (sides.length !== 1) return null;
  return side === 'top' || side === 'bottom' ? side : null;
}

/** Where a scene break stands beside a paragraph. */
export type BreakPlace = 'before' | 'after' | null;

/**
 * Where a paragraph's line parts two scenes.
 *
 * @param borders - the paragraph's borders
 * @param previous - the borders of the paragraph before it, if there is one
 * @param next - the borders of the paragraph after it, if there is one
 * @returns the place of the scene break, or null for none
 */
export function breakPlaceOf(
  borders: ParagraphBorders,
  previous: ParagraphBorders | undefined,
  next: ParagraphBorders | undefined,
): BreakPlace {
  const side = lineSideOf(borders);
  if (side === null) return null;
  // A line above is drawn over the first paragraph of a group, a line below under the last one.
  const neighbor = side === 'top' ? previous : next;
  const isShared =
    neighbor !== undefined && lineSideOf(neighbor) === side && neighbor[side] === borders[side];
  if (isShared) return null;
  return side === 'top' ? 'before' : 'after';
}
