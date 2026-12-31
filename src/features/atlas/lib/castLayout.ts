/**
 * Finds a place for everybody on the relationship map, so that no lines cross (story S1-E17-39).
 *
 * How: everybody starts at a random place. Then one person at a time tries another place, or swaps
 * with somebody. A better place is kept. Early on a worse one is sometimes kept too, so the map
 * doesn't get stuck; that chance goes down to nothing ("simulated annealing"). The random numbers
 * come from fixed seeds, so the same cast at the same width always gives the same map. It stops at
 * the first seed that gives a clear map, and else keeps the best one.
 *
 * It takes from 0.1 to a few seconds, so it runs in a background worker (castLayoutWorker.ts).
 * Who calls it: castLayoutWorker.ts and makeCastLayout.ts. What it calls: castLayoutEnergy.ts.
 */
import { countFaults, placeCost, type LayoutBoard, type MapPair } from './castLayoutEnergy';
import {
  seededNumbers,
  type MapPerson,
  type MapPoint,
  type PlacedPerson,
} from './castLayoutGeometry';

/** What the layout needs. */
export interface LayoutOrder {
  people: MapPerson[];
  /** One line for each two people, by their places in `people`. */
  pairs: MapPair[];
  /** The width of the map's box, in pixels. */
  width: number;
  /** The protagonist, by their place in `people`, or null. */
  focus: number | null;
}

/** The finished map. */
export interface CastLayout {
  height: number;
  /** The middle of each face, in the order of `people`. */
  places: MapPoint[];
  /** How many faults are left; 0 is a clear map. */
  faults: number;
}

/** The free room between the drawing and the box's edge, top and bottom. */
const edgeRoom = 16;
/** How many seeds are tried: a very large cast gets fewer, because each one takes long. */
const seedsToTry = 12;
const seedsForLargeCast = 3;
const largeCast = 40;

/**
 * The height the drawing may use: enough room for the cast, more on a narrow screen.
 *
 * @param people - how many people are on the map
 * @param width - the width of the box
 * @returns the height in pixels
 */
export function roomyHeight(people: number, width: number): number {
  return Math.max(420, Math.round((people * 26000) / width + 160));
}

/** Keeps a person inside the box, name and all. */
function keepInside(board: LayoutBoard, person: PlacedPerson): void {
  const half = person.width / 2 + 4;
  const top = person.face / 2 + 6;
  const bottom = board.height - person.height + person.face / 2 - 6;
  person.x = Math.max(half, Math.min(board.width - half, person.x));
  person.y = Math.max(top, Math.min(bottom, person.y));
}

/** Everybody at a random first place. */
function startBoard(order: LayoutOrder, random: () => number): LayoutBoard {
  const count = order.people.length;
  const height = roomyHeight(count, order.width);
  const roomEach = Math.sqrt((order.width * height) / count);
  const board: LayoutBoard = {
    people: order.people.map((person) => ({
      ...person,
      x: person.width / 2 + random() * (order.width - person.width),
      y: person.face / 2 + random() * (height - person.height),
    })),
    pairs: order.pairs,
    pairsOf: order.people.map((_, index) =>
      order.pairs.flatMap((pair, pairIndex) => (pair.includes(index) ? [pairIndex] : [])),
    ),
    width: order.width,
    height,
    idealLine: Math.max(105, Math.min(190, roomEach * 0.85)),
    focus: order.focus,
  };
  board.people.forEach((person) => keepInside(board, person));
  return board;
}

/** True when a change is kept: always when it is better, by chance when it is worse. */
function isKept(costBefore: number, costAfter: number, heat: number, random: () => number) {
  return costAfter <= costBefore || random() <= Math.exp((costBefore - costAfter) / heat);
}

/** Swaps two people when that makes the map better, which untangles lines a small step can't. */
function trySwap(board: LayoutBoard, index: number, heat: number, random: () => number): void {
  const otherIndex = Math.floor(random() * board.people.length);
  if (otherIndex === index) return;
  const person = board.people[index] as PlacedPerson;
  const other = board.people[otherIndex] as PlacedPerson;
  const [a, b] = [
    { x: person.x, y: person.y },
    { x: other.x, y: other.y },
  ];
  const before = placeCost(board, index) + placeCost(board, otherIndex);
  Object.assign(person, b);
  Object.assign(other, a);
  keepInside(board, person);
  keepInside(board, other);
  const after = placeCost(board, index) + placeCost(board, otherIndex);
  if (isKept(before, after, heat, random)) return;
  Object.assign(person, a);
  Object.assign(other, b);
}

/** Moves one person a random step, at most `reach` pixels, when that makes the map better. */
function tryStep(
  board: LayoutBoard,
  index: number,
  { heat, reach }: { heat: number; reach: number },
  random: () => number,
): void {
  const person = board.people[index] as PlacedPerson;
  const { x, y } = person;
  const before = placeCost(board, index);
  person.x += (random() * 2 - 1) * reach;
  person.y += (random() * 2 - 1) * reach;
  keepInside(board, person);
  if (isKept(before, placeCost(board, index), heat, random)) return;
  person.x = x;
  person.y = y;
}

/** One whole try with one seed. */
function settle(order: LayoutOrder, seed: number): LayoutBoard {
  const random = seededNumbers(seed * 7919);
  const board = startBoard(order, random);
  const count = board.people.length;
  const steps = 9000 + count * 250;
  for (let step = 0; step < steps; step += 1) {
    // Hot and with big steps at first, cold and with small ones at the end.
    const done = step / steps;
    const heat = 14 * (1 - done) ** 2 + 0.02;
    const index = Math.floor(random() * count);
    if (random() < 0.12 && done < 0.8) {
      trySwap(board, index, heat, random);
    } else {
      const reach = Math.max(board.width, board.height) * (0.5 * (1 - done) ** 2 + 0.006);
      tryStep(board, index, { heat, reach }, random);
    }
  }
  return board;
}

/** Cuts the empty room above and below the drawing, and rounds the places. */
function trimmed(people: PlacedPerson[]): Omit<CastLayout, 'faults'> {
  const top = Math.min(...people.map((person) => person.y - person.face / 2));
  const bottom = Math.max(...people.map((person) => person.y - person.face / 2 + person.height));
  return {
    height: Math.ceil(bottom - top + 2 * edgeRoom),
    places: people.map((person) => ({
      x: Math.round(person.x * 10) / 10,
      y: Math.round((person.y - top + edgeRoom) * 10) / 10,
    })),
  };
}

/**
 * Places the cast.
 *
 * @param order - the people, the lines, the width of the box and the protagonist
 * @returns the height the map needs, everybody's place and how many faults are left
 */
export function layoutCast(order: LayoutOrder): CastLayout {
  if (order.people.length === 0) return { height: 0, places: [], faults: 0 };
  const seeds = order.people.length > largeCast ? seedsForLargeCast : seedsToTry;
  let best: { board: LayoutBoard; faults: number } | null = null;
  for (let seed = 1; seed <= seeds; seed += 1) {
    const board = settle(order, seed);
    const { crossings, throughPeople, overlaps } = countFaults(board.people, board.pairs);
    const faults = crossings + throughPeople + overlaps;
    if (best === null || faults < best.faults) best = { board, faults };
    // A clear map: nothing better to find.
    if (faults === 0) break;
  }
  const { board, faults } = best as { board: LayoutBoard; faults: number };
  return { ...trimmed(board.people), faults };
}
