/**
 * Tests for the cards of the About us numbers (S1-E5-47): whichever numbers are 0, the cards that
 * stay fill every row, on large screens and on phones, and keep their order.
 */
import { describe, expect, it } from 'vitest';

import type { AboutNumbers } from '../api/aboutNumbers';

import { aboutNumberCards, type AboutCard } from './aboutNumberCards';

/** Six numbers above 0. */
const full: AboutNumbers = {
  members: 312,
  countries: [{ code: 'RO', members: 40 }],
  memberWorks: 1204,
  languages: 131,
  classicAuthors: 9700,
  classicWorks: 24150,
};

/** What each number is when it has nothing to show. */
const empty: AboutNumbers = {
  members: 0,
  countries: [],
  memberWorks: 0,
  languages: 0,
  classicAuthors: 0,
  classicWorks: 0,
};

const names = Object.keys(full) as (keyof AboutNumbers)[];

/** Every way in which some of the six numbers can be 0: 64 cases. */
const everyCase = Array.from({ length: 2 ** names.length }, (_, bits) => {
  const missing = names.filter((_name, place) => (bits >> place) % 2 === 1);
  const numbers = { ...full };
  for (const name of missing) Object.assign(numbers, { [name]: empty[name] });
  return { missing, numbers };
});

/** Says whether cards of these widths fill each row to its end. */
function fillsRows(widths: number[], columns: number): boolean {
  let used = 0;
  for (const width of widths) {
    used = used === columns ? width : used + width;
    if (used > columns) return false;
  }
  return used === columns;
}

/** The widths on large screens. */
const largeWidths = (cards: AboutCard[]) => cards.map((card) => card.columns);

describe('the cards of the About us numbers', () => {
  it('stands as on the board with all six, and with five without the countries', () => {
    expect(largeWidths(aboutNumberCards(full))).toEqual([4, 8, 8, 4, 4, 8]);
    expect(largeWidths(aboutNumberCards({ ...full, countries: [] }))).toEqual([6, 6, 3, 3, 6]);
  });

  it('leaves no hole and keeps the order, whichever numbers are 0', () => {
    for (const { missing, numbers } of everyCase) {
      const cards = aboutNumberCards(numbers);
      const shown = names.filter((name) => !missing.includes(name));
      expect(cards.map((card) => card.name)).toEqual(shown);
      if (cards.length === 0) continue;
      expect(fillsRows(largeWidths(cards), 12), `large, without ${missing.join()}`).toBe(true);
      const smallWidths = cards.map((card) => (card.isHalf ? 1 : 2));
      expect(fillsRows(smallWidths, 2), `small, without ${missing.join()}`).toBe(true);
    }
  });

  it('shows one or two cards too, over the whole row', () => {
    const one = { ...empty, classicWorks: full.classicWorks };
    expect(largeWidths(aboutNumberCards(one))).toEqual([12]);
    expect(largeWidths(aboutNumberCards({ ...one, members: full.members }))).toEqual([6, 6]);
    expect(aboutNumberCards(empty)).toEqual([]);
  });

  it('shows works by members from 2 works on, because the label is a plural', () => {
    const shown = (memberWorks: number) =>
      aboutNumberCards({ ...full, memberWorks }).some((card) => card.name === 'memberWorks');
    expect([0, 1, 2].map(shown)).toEqual([false, false, true]);
  });

  it('gives the list of countries at least half of the row', () => {
    for (const { numbers } of everyCase) {
      const countries = aboutNumberCards(numbers).find((card) => card.name === 'countries');
      expect(countries?.columns ?? 12).toBeGreaterThanOrEqual(6);
    }
  });
});
