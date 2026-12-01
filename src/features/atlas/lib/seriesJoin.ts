/**
 * The rules behind "What <book> brings" (PREMIUM-2c, board E41), kept apart from the screen so
 * they can be tested: the lines of a same-name pair side by side, which of them differ, the
 * default choices and what Merge into one sends.
 *
 * Who calls it: components/SeriesJoinPage.tsx and its parts. What it calls: the sheet field order
 * from api/characters.ts.
 */
import { sheetGroups } from '../api/characters';
import type { JoinOtherItem, JoinPair, OtherItemChoice } from '../api/seriesJoin';

/** One line of a pair: its key as Merge sends it, and each side's value ('' when empty). */
export interface PairLine {
  /** 'role', 'sheet.<field>', 'body' or 'tags'. */
  key: string;
  seriesValue: string;
  bookValue: string;
}

/** A sheet's fields in the order the character sheet shows them, the line under the name first. */
const sheetOrder: string[] = ['summary', ...Object.values(sheetGroups).flat()];

/**
 * The lines of a pair, in the sheet's order, leaving out lines both sides leave empty.
 *
 * @param pair - a book's item and the series item of the same name
 * @returns a character's role and sheet lines, or an entry's text and tags
 */
export function pairLines(pair: JoinPair): PairLine[] {
  // Step 1: an entry has two lines, its text and its tags.
  if (pair.kind === 'entry') {
    return [
      { key: 'body', seriesValue: pair.seriesItem.body ?? '', bookValue: pair.bookItem.body ?? '' },
      {
        key: 'tags',
        seriesValue: (pair.seriesItem.tags ?? []).join(', '),
        bookValue: (pair.bookItem.tags ?? []).join(', '),
      },
    ].filter((line) => line.seriesValue !== '' || line.bookValue !== '');
  }
  // Step 2: a character has its role, then each sheet line either side filled in.
  const seriesSheet = pair.seriesItem.sheet ?? {};
  const bookSheet = pair.bookItem.sheet ?? {};
  const sheetLines = sheetOrder
    .map((field) => ({
      key: `sheet.${field}`,
      seriesValue: (seriesSheet[field] ?? '').trim(),
      bookValue: (bookSheet[field] ?? '').trim(),
    }))
    .filter((line) => line.seriesValue !== '' || line.bookValue !== '');
  const roleLine = {
    key: 'role',
    seriesValue: pair.seriesItem.role ?? '',
    bookValue: pair.bookItem.role ?? '',
  };
  return [roleLine, ...sheetLines];
}

/**
 * The lines where both sides say something different, which the writer picks one by one when
 * merging. A line only the book has is added anyway, so it needs no pick.
 *
 * @param lines - the pair's lines
 * @returns the lines to pick
 */
export function linesToPick(lines: PairLine[]): PairLine[] {
  return lines.filter(
    (line) =>
      line.seriesValue !== '' && line.bookValue !== '' && line.seriesValue !== line.bookValue,
  );
}

/**
 * What Merge into one sends: every line the writer picked from the book, and every line only the
 * book has (the database keeps the series value of every other line).
 *
 * @param lines - the pair's lines
 * @param bookPicks - the keys of the differing lines the writer picked from this book
 * @returns the picks, each key set to 'book'
 */
export function mergePicks(
  lines: PairLine[],
  bookPicks: ReadonlySet<string>,
): Record<string, 'book'> {
  const picks: Record<string, 'book'> = {};
  for (const line of lines) {
    // Step 1: a line only the book has always comes along; a picked line comes from the book.
    const isOnlyInBook = line.seriesValue === '' && line.bookValue !== '';
    if (isOnlyInBook || bookPicks.has(line.key)) picks[line.key] = 'book';
  }
  return picks;
}

/**
 * The screen's starting choice for each other item (board E41): characters and Story world
 * entries move into the series, ideas stay with the book.
 *
 * @param others - the book's other items
 * @returns one choice per item
 */
export function defaultOtherChoices(others: JoinOtherItem[]): OtherItemChoice[] {
  return others.map((item) => ({
    kind: item.kind,
    id: item.id,
    choice: item.kind === 'idea' ? 'keep' : 'move',
  }));
}

/**
 * Whether a book brings anything to choose about, so the flow can skip a book with nothing.
 *
 * @param choices - the pairs and the other items
 * @returns true when there is at least one pair or one item
 */
export function bringsAnything(choices: { sameName: unknown[]; others: unknown[] }): boolean {
  return choices.sameName.length > 0 || choices.others.length > 0;
}

/**
 * The address of the next book to join after this one, or of the series Atlas when none is left.
 * Make a series sends the writer through each book in turn (`?next=book-two,book-three`).
 *
 * @param seriesSlug - the series' address
 * @param nextSlugs - the books still to go, in order
 * @returns the next address
 */
export function nextJoinAddress(seriesSlug: string, nextSlugs: string[]): string {
  const [nextSlug, ...rest] = nextSlugs;
  if (nextSlug === undefined) return `/plan/series/${seriesSlug}`;
  return joinAddress(seriesSlug, nextSlug, rest);
}

/**
 * The address of "What <book> brings".
 *
 * @param seriesSlug - the series' address
 * @param storySlug - the book's address
 * @param nextSlugs - the books to go through after this one
 * @returns /plan/series/<series>/add/<book>, with ?next= when more books follow
 */
export function joinAddress(
  seriesSlug: string,
  storySlug: string,
  nextSlugs: string[] = [],
): string {
  const base = `/plan/series/${seriesSlug}/add/${storySlug}`;
  return nextSlugs.length === 0 ? base : `${base}?next=${nextSlugs.join(',')}`;
}
