/**
 * How bad one place on the relationship map is (story S1-E17-39). The layout tries many places and
 * keeps the ones with a low score, so the score says what a clear map is: no lines that cross, no
 * line through a face or a name, room round everybody, short lines and no two lines on top of
 * each other. The numbers are the ones of Sasha's tested example, approved by Robert, 31 Dec 2026.
 *
 * Who calls it: castLayout.ts. What it calls: castLayoutGeometry.ts.
 */
import {
  angleBetween,
  lineHitsPerson,
  linesCross,
  overlapOf,
  type PlacedPerson,
} from './castLayoutGeometry';

/** A line between two people, by their places in the list. */
export type MapPair = readonly [number, number];

/** What the layout works with while it looks for good places. */
export interface LayoutBoard {
  people: PlacedPerson[];
  pairs: readonly MapPair[];
  /** For each person, the lines that start or end at them, by their places in `pairs`. */
  pairsOf: number[][];
  width: number;
  height: number;
  /** The length a line would like to have. */
  idealLine: number;
  /** The person drawn toward the middle (the protagonist), or null. */
  focus: number | null;
}

/** What each fault costs. A crossing costs most, because crossings are what readers complained of. */
const crossingCost = 26;
const lineThroughPersonCost = 16;
const overlapCost = 40;
const narrowAngleCost = 14;
/** Two lines from one person want at least this angle between them, in radians (20 degrees). */
const narrowAngle = 0.35;
/** The free room between two people, and between a line and a person, in map pixels. */
const personGap = 13;
const lineGap = 5;

/** What one person's distance to everybody else costs: too close, or on top of each other. */
function crowdingCost(board: LayoutBoard, index: number): number {
  const person = board.people[index] as PlacedPerson;
  let cost = 0;
  board.people.forEach((other, otherIndex) => {
    if (otherIndex === index) return;
    const overlap = overlapOf(person, other, personGap);
    if (overlap > 0) cost += overlapCost + overlap;
    // People push each other away a little, so the map fills its box evenly.
    const distance = (person.x - other.x) ** 2 + (person.y - other.y) ** 2 + 1;
    cost += (board.idealLine ** 2 * 0.9) / distance;
  });
  return cost;
}

/** The person two lines share, or -1 when they have nobody in common. */
function sharedPerson(pair: MapPair, other: MapPair): number {
  if (pair[0] === other[0] || pair[0] === other[1]) return pair[0];
  return pair[1] === other[0] || pair[1] === other[1] ? pair[1] : -1;
}

/** What one line costs beside another: a crossing, or a too narrow angle where they meet. */
function twoLinesCost(people: PlacedPerson[], pair: MapPair, other: MapPair): number {
  const a = people[pair[0]] as PlacedPerson;
  const b = people[pair[1]] as PlacedPerson;
  const c = people[other[0]] as PlacedPerson;
  const d = people[other[1]] as PlacedPerson;
  const shared = sharedPerson(pair, other);
  if (shared < 0) return linesCross(a, b, c, d) ? crossingCost : 0;
  const from = people[shared] as PlacedPerson;
  const angle = angleBetween(from, from === a ? b : a, from === c ? d : c);
  return angle < narrowAngle ? (narrowAngle - angle) * narrowAngleCost : 0;
}

/** What one line costs: its length, the lines it meets and the people it runs through. */
function lineCost(board: LayoutBoard, pairIndex: number): number {
  const pair = board.pairs[pairIndex] as MapPair;
  const from = board.people[pair[0]] as PlacedPerson;
  const to = board.people[pair[1]] as PlacedPerson;
  const length = Math.hypot(from.x - to.x, from.y - to.y) / board.idealLine;
  let cost = (length - 1) ** 2 * (length > 1 ? 1.6 : 1);
  board.pairs.forEach((other, otherIndex) => {
    if (otherIndex !== pairIndex) cost += twoLinesCost(board.people, pair, other);
  });
  board.people.forEach((person, index) => {
    if (index === pair[0] || index === pair[1]) return;
    if (lineHitsPerson(from, to, person, lineGap)) cost += lineThroughPersonCost;
  });
  return cost;
}

/** What it costs that other people's lines run through one person. */
function strangersLinesCost(board: LayoutBoard, index: number): number {
  const person = board.people[index] as PlacedPerson;
  let cost = 0;
  for (const pair of board.pairs) {
    if (pair[0] === index || pair[1] === index) continue;
    const from = board.people[pair[0]] as PlacedPerson;
    const to = board.people[pair[1]] as PlacedPerson;
    if (lineHitsPerson(from, to, person, lineGap)) cost += lineThroughPersonCost;
  }
  return cost;
}

/** What it costs that the protagonist stands away from the middle of the map. */
function awayFromMiddleCost(board: LayoutBoard, index: number): number {
  if (board.focus !== index) return 0;
  const person = board.people[index] as PlacedPerson;
  const across = (person.x - board.width / 2) / board.width;
  const down = (person.y - board.height * 0.45) / board.height;
  return across ** 2 * 6 + down ** 2 * 6;
}

/**
 * How bad the place of one person is right now. Lower is better.
 *
 * @param board - everybody's places and lines
 * @param index - the person, by their place in the list
 * @returns the score
 */
export function placeCost(board: LayoutBoard, index: number): number {
  let cost = crowdingCost(board, index);
  for (const pairIndex of board.pairsOf[index] ?? []) cost += lineCost(board, pairIndex);
  return cost + strangersLinesCost(board, index) + awayFromMiddleCost(board, index);
}

/**
 * Counts what a reader would see go wrong: lines that cross, lines through a face or a name, and
 * people on top of each other.
 *
 * @param people - everybody with their place
 * @param pairs - the lines
 * @returns the three counts; all 0 is a clear map
 */
export function countFaults(
  people: readonly PlacedPerson[],
  pairs: readonly MapPair[],
): { crossings: number; throughPeople: number; overlaps: number } {
  const faults = { crossings: 0, throughPeople: 0, overlaps: 0 };
  const placeOf = (index: number) => people[index] as PlacedPerson;
  pairs.forEach(([a, b], index) => {
    // Lines that share a person meet there, which is no crossing.
    for (const [c, d] of pairs.slice(index + 1)) {
      if (a === c || a === d || b === c || b === d) continue;
      if (linesCross(placeOf(a), placeOf(b), placeOf(c), placeOf(d))) faults.crossings += 1;
    }
    people.forEach((person, other) => {
      if (other === a || other === b) return;
      if (lineHitsPerson(placeOf(a), placeOf(b), person, 0)) faults.throughPeople += 1;
    });
  });
  people.forEach((person, index) => {
    for (const other of people.slice(index + 1)) {
      if (overlapOf(person, other, 0) > 0) faults.overlaps += 1;
    }
  });
  return faults;
}
