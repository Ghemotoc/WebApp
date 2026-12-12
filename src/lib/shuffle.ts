/**
 * shuffle: a fresh order for a short list on every page load (Robert, 12 Dec 2026: "whenever
 * people refresh the page, the works should be shuffled"; his decision card the same morning:
 * the home page's Completed row, the Read band's covers and the classics card shuffle, Trending
 * keeps its ranked order).
 *
 * The order comes from one random seed that a component draws once when it mounts, so the list
 * stays still while the visitor reads (a re-render or a background refetch of the same stories
 * keeps the same order) and changes only on the next page load.
 * Who uses it: DiscoverShelf (its isShuffled rows) and LandingCovers. What it calls: nothing.
 */
import { useMemo, useState } from 'react';

/**
 * A small seeded random number source (mulberry32): the same seed always gives the same numbers,
 * which is what keeps one page load's order still.
 *
 * @param seed - any whole number
 * @returns a function that gives the next number between 0 (included) and 1 (left out)
 */
export function seededRandom(seed: number): () => number {
  let state = seed >>> 0;
  return () => {
    // Step 1: move the state on by a fixed odd number, wrapping at 32 bits.
    state = (state + 0x6d2b79f5) >>> 0;
    // Step 2: mix its bits so nearby states give unrelated numbers.
    let mixed = Math.imul(state ^ (state >>> 15), 1 | state);
    mixed = (mixed + Math.imul(mixed ^ (mixed >>> 7), 61 | mixed)) ^ mixed;
    // Step 3: scale the 32-bit result to a number from 0 up to 1.
    return ((mixed ^ (mixed >>> 14)) >>> 0) / 4294967296;
  };
}

/**
 * A shuffled copy of a list (the Fisher-Yates shuffle); the list itself is left as it was.
 *
 * @param items - the list
 * @param random - where the random numbers come from (a seeded source, or Math.random)
 * @returns the same items in a new order
 */
export function shuffledCopy<Item>(items: readonly Item[], random: () => number): Item[] {
  const copy = [...items];
  // Walk from the end: each place swaps with a random place at or before it.
  for (let place = copy.length - 1; place > 0; place -= 1) {
    const other = Math.floor(random() * (place + 1));
    const kept = copy[place] as Item;
    copy[place] = copy[other] as Item;
    copy[other] = kept;
  }
  return copy;
}

/**
 * The list in this page load's shuffled order, or as it came when shuffling is off.
 *
 * @param items - the list, or undefined while it loads
 * @param isOn - false keeps the list's own order (Trending's ranking)
 * @returns the items to show
 */
export function useShuffledOnce<Item>(items: readonly Item[] | undefined, isOn = true): Item[] {
  // One seed per mount: a refresh mounts the page again and draws a new one.
  const [seed] = useState(() => Math.floor(Math.random() * 4294967296));
  return useMemo(() => {
    if (items === undefined) return [];
    if (!isOn) return [...items];
    return shuffledCopy(items, seededRandom(seed));
  }, [items, isOn, seed]);
}
