/**
 * aboutNumberCards: which cards the numbers of the About us page have, and how wide each one is
 * (S1-E5-15, S1-E5-47).
 *
 * The rule: a number that is 0 or 1 has no card, because its label is a plural ("works by members";
 * Anna, 31 Dec 2026), and the cards that stay close up without a hole. With
 * fewer than three cards the section says too little, so there are none at all.
 * Who calls it: components/about/AboutNumbers.tsx. What it calls: nothing.
 */
import type { AboutNumbers } from '../api/aboutNumbers';

/** The cards by name, in the order they stand (Robert, 22 Dec 2026). */
const cardOrder = [
  'members',
  'countries',
  'memberWorks',
  'languages',
  'classicAuthors',
  'classicWorks',
] as const;

/** One card's name. */
export type AboutCardName = (typeof cardOrder)[number];

/** One card and the columns it takes. */
export interface AboutCard {
  name: AboutCardName;
  /** Out of twelve, on large screens. */
  columns: number;
  /** True when it takes half of a phone's or tablet's width, beside the next or previous card. */
  isHalf: boolean;
}

/** The smallest number with a card: the labels are plurals in every language. */
const smallestNumber = 2;

/** With fewer cards than this, the section is left out. */
const fewestCards = 3;

/** The cards with a large number: works by members and classic works. */
const bigCards: readonly AboutCardName[] = ['memberWorks', 'classicWorks'];

/** The two short cards, which share a row on phones and tablets. */
const shortCards: readonly AboutCardName[] = ['languages', 'classicAuthors'];

/**
 * Says whether a card has something to show.
 *
 * @param numbers - the live numbers
 * @param name - the card
 * @returns false for a 0 or a 1, and for the countries while none has 5 members
 */
function hasSomethingToShow(numbers: AboutNumbers, name: AboutCardName): boolean {
  return name === 'countries' ? numbers.countries.length > 0 : numbers[name] >= smallestNumber;
}

/**
 * Shares the cards out over rows on large screens.
 *
 * @param names - the cards that show, in order
 * @returns the rows: 2 + 2 + 2, 2 + 3, 2 + 2, or 3 (2 + 1 when the wide countries' card is there)
 */
function rowsOf(names: AboutCardName[]): AboutCardName[][] {
  // Step 1: three cards fit in one row, unless one of them is the countries' list.
  if (names.length === 3 && !names.includes('countries')) return [names];
  // Step 2: five cards end in a row of three; every other number goes two by two.
  if (names.length === 5) return [names.slice(0, 2), names.slice(2)];
  return [names.slice(0, 2), names.slice(2, 4), names.slice(4)].filter((row) => row.length > 0);
}

/**
 * The card that gets more room than the others in its row.
 *
 * @param row - the cards of one row
 * @returns the countries' list, else the only big number; undefined when the cards are equals
 */
function widestIn(row: AboutCardName[]): AboutCardName | undefined {
  // Step 1: names of countries need the most room.
  if (row.includes('countries')) return 'countries';
  // Step 2: members beside works are equals, as on the board without countries.
  if (row.length === 2 && row.includes('members')) return undefined;
  const big = row.filter((card) => bigCards.includes(card));
  return big.length === 1 ? big[0] : undefined;
}

/** The columns by the number of cards in a row: the widest card, the others, or equals. */
const rowColumns: Record<number, { widest: number; other: number; equal: number }> = {
  1: { widest: 12, other: 12, equal: 12 },
  2: { widest: 8, other: 4, equal: 6 },
  3: { widest: 6, other: 3, equal: 4 },
};

/**
 * How wide one card is in its row, so that the row is always twelve columns.
 *
 * @param name - the card
 * @param row - its row, one to three cards
 * @returns the number of columns
 */
function columnsIn(name: AboutCardName, row: AboutCardName[]): number {
  const columns = rowColumns[row.length];
  if (columns === undefined) return 12;
  const widest = widestIn(row);
  if (widest === undefined) return columns.equal;
  return name === widest ? columns.widest : columns.other;
}

/**
 * The cards of the section.
 *
 * @param numbers - the live numbers
 * @returns the cards in order with their widths; none when fewer than three have a number
 */
export function aboutNumberCards(numbers: AboutNumbers): AboutCard[] {
  // Step 1: leave out every 0 and 1.
  const names = cardOrder.filter((name) => hasSomethingToShow(numbers, name));
  if (names.length < fewestCards) return [];
  // Step 2: the two short cards share a row on small screens only when both are there.
  const areShortCardsPaired = shortCards.every((name) => names.includes(name));
  // Step 3: give each card its width.
  return rowsOf(names).flatMap((row) =>
    row.map((name) => ({
      name,
      columns: columnsIn(name, row),
      isHalf: areShortCardsPaired && shortCards.includes(name),
    })),
  );
}
