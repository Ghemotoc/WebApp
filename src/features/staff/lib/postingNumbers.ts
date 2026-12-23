/**
 * The five posting numbers on the staff Metrics page and how each is read from a week's counts
 * (story S1-E15-07). Everything here is pure.
 *
 * Who uses it: PostingSection, PostingChart and PostingTable.
 */
import type { PostingWeek } from '../api/postingNumbers';

/** The five numbers, in the page's order. */
export const postingMeasures = [
  'regular',
  'weekly',
  'newcomers',
  'secondPiece',
  'firstAnswered',
] as const;
export type PostingMeasure = (typeof postingMeasures)[number];

/** A number: how many, and out of how many when it is a share. */
export interface PostingReading {
  count: number;
  /** null for the two plain counts. */
  outOf: number | null;
}

/**
 * A week's reading of one number.
 *
 * @param week - the week's counts
 * @param measure - the number
 * @returns how many, and out of how many
 */
export function readingOf(week: PostingWeek, measure: PostingMeasure): PostingReading {
  switch (measure) {
    case 'regular':
      return { count: week.regularPosters, outOf: null };
    case 'weekly':
      return { count: week.weeklyPosters, outOf: null };
    case 'newcomers':
      return { count: week.newcomersPublished, outOf: week.newcomers };
    case 'secondPiece':
      return { count: week.secondPieces, outOf: week.firstPieces };
    case 'firstAnswered':
      return { count: week.firstPiecesAnswered, outOf: week.firstPiecesDue };
  }
}

/** Whether a number is a share, shown in per cent. */
export function isShare(measure: PostingMeasure): boolean {
  return measure !== 'regular' && measure !== 'weekly';
}

/**
 * The value a graph draws: the count, or the share in whole per cent.
 *
 * @param reading - from readingOf()
 * @returns the value, or null for a share of nobody, which has no number yet and is never 0%
 */
export function postingValue({ count, outOf }: PostingReading): number | null {
  if (outOf === null) return count;
  return outOf === 0 ? null : Math.round((count / outOf) * 100);
}
