/**
 * missingParts: the contents of a classic collection with its missing parts in their place
 * (boards B21-ClassicMissing and B22-ReaderContents; Robert, 1 Dec 2026).
 *
 * Pure functions, so the story page's list and the reader's Contents share one set of rules:
 *   - a missing part sits after the chapter it follows (by the chapter's position);
 *   - a run of three or more missing parts folds into one row ("Parts 5 to 11"), which the reader
 *     can open; one or two missing parts show one by one;
 *   - with "Show missing parts" off, only the chapters are listed;
 *   - the list loads 60 parts at a time, chapters and missing parts both counted (B21).
 * Who uses it: ClassicContentsList (story page) and ChapterContentsPlace (reader).
 */
import type { MissingPart } from '../api/missingParts';

/** How many missing parts in a row fold into one row (B21: "runs of 3+ fold"). */
export const foldFrom = 3;

/** How many parts the list loads at a time (B21: "Ghazals 1 to 60 of 495, Show the next 60"). */
export const partsPerLoad = 60;

/** A row of the contents: a chapter, one missing part or a folded run of them. */
export type ContentsEntry<Chapter> =
  | { type: 'chapter'; chapter: Chapter; partNumber: number }
  | { type: 'missing'; key: string; title: string; partNumber: number }
  | { type: 'missingRun'; key: string; titles: string[]; firstPartNumber: number };

/** What the entries are built from. */
export interface ContentsInput<Chapter> {
  /** The readable chapters, in order, each with its position in the story. */
  chapters: Chapter[];
  positionOf: (chapter: Chapter) => number;
  missing: MissingPart[];
}

/**
 * The missing parts that come after each chapter position, in order.
 *
 * @param missing - the parts, in the work's order
 * @returns a map from the position they follow to their titles
 */
function missingByPlace(missing: MissingPart[]): Map<number, string[]> {
  const byPlace = new Map<number, string[]>();
  for (const part of missing) {
    const titles = byPlace.get(part.afterPosition) ?? [];
    titles.push(part.title);
    byPlace.set(part.afterPosition, titles);
  }
  return byPlace;
}

/**
 * The rows for one run of missing parts: each on its own, or one folded row for three or more.
 *
 * @param titles - the run's titles, in order
 * @param firstPartNumber - the first part's number in the whole work
 * @returns the rows
 */
function runEntries<Chapter>(titles: string[], firstPartNumber: number): ContentsEntry<Chapter>[] {
  // Step 1: a long run folds into one row (B21: "Ghazals 5 to 11, 7 not in the library").
  if (titles.length >= foldFrom) {
    return [{ type: 'missingRun', key: `run-${firstPartNumber}`, titles, firstPartNumber }];
  }
  // Step 2: a short one shows each part, greyed out.
  return titles.map((title, index) => ({
    type: 'missing',
    key: `part-${firstPartNumber + index}`,
    title,
    partNumber: firstPartNumber + index,
  }));
}

/**
 * Every row of the contents, in the work's order.
 *
 * @param input - the chapters, how to read a chapter's position, and the missing parts
 * @returns the rows: chapters, missing parts and folded runs
 */
export function contentsEntries<Chapter>(input: ContentsInput<Chapter>): ContentsEntry<Chapter>[] {
  const byPlace = missingByPlace(input.missing);
  const entries: ContentsEntry<Chapter>[] = [];
  let partNumber = 1;
  // Step 1: the parts before the first chapter (after position 0).
  const opening = byPlace.get(0) ?? [];
  entries.push(...runEntries<Chapter>(opening, partNumber));
  partNumber += opening.length;
  // Step 2: each chapter, then the parts that follow it.
  for (const chapter of input.chapters) {
    entries.push({ type: 'chapter', chapter, partNumber });
    partNumber += 1;
    const following = byPlace.get(input.positionOf(chapter)) ?? [];
    entries.push(...runEntries<Chapter>(following, partNumber));
    partNumber += following.length;
  }
  return entries;
}

/**
 * How many parts a row stands for: one, or the length of a folded run.
 *
 * @param entry - the row
 * @returns the count
 */
export function partsInEntry<Chapter>(entry: ContentsEntry<Chapter>): number {
  return entry.type === 'missingRun' ? entry.titles.length : 1;
}

/**
 * The rows of the first pages: rows until the parts shown reach the limit. A folded run that
 * crosses the limit is cut there (board B22: the footer says "60 of 495", never "1 to 495" because
 * one long run of missing parts came in whole); its first part folds again, or shows part by part
 * when fewer than three are left, and the rest comes with "Show the next 60".
 *
 * @param entries - every row
 * @param partLimit - how many parts to show (60, then 120, …)
 * @returns the rows to draw and how many parts they cover
 */
export function firstParts<Chapter>(
  entries: ContentsEntry<Chapter>[],
  partLimit: number,
): { shown: ContentsEntry<Chapter>[]; partsShown: number } {
  const shown: ContentsEntry<Chapter>[] = [];
  let partsShown = 0;
  for (const entry of entries) {
    const room = partLimit - partsShown;
    if (room <= 0) break;
    // Step 1: a run longer than the room left is cut to it.
    if (entry.type === 'missingRun' && entry.titles.length > room) {
      shown.push(...runEntries<Chapter>(entry.titles.slice(0, room), entry.firstPartNumber));
      partsShown += room;
      break;
    }
    // Step 2: any other row comes in whole.
    shown.push(entry);
    partsShown += partsInEntry(entry);
  }
  return { shown, partsShown };
}

/**
 * Leaves the missing parts out, for "Show missing parts" off.
 *
 * @param entries - every row
 * @returns the chapters only
 */
export function chaptersOnly<Chapter>(entries: ContentsEntry<Chapter>[]): ContentsEntry<Chapter>[] {
  return entries.filter((entry) => entry.type === 'chapter');
}
