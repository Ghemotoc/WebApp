/**
 * The small sums behind the relationship map's layout (story S1-E17-39): do two lines cross, does
 * a line run through somebody's face or name, and a random row that is the same every time.
 *
 * Who calls it: castLayoutEnergy.ts and castLayout.ts. What it calls: nothing.
 */

/** A point on the map, in map pixels. */
export interface MapPoint {
  x: number;
  y: number;
}

/** One person to place: the room their face and name take, in map pixels. */
export interface MapPerson {
  id: string;
  /** The widest of the face and the name. */
  width: number;
  /** From the top of the face to the bottom of the name. */
  height: number;
  /** The face's width, which is also its height. */
  face: number;
}

/** A person with a place: x and y are the middle of the face. */
export type PlacedPerson = MapPerson & MapPoint;

/**
 * A row of random-looking numbers that is the same for the same seed (the public-domain
 * "mulberry32" recipe), so the same cast always gets the same map.
 *
 * @param seed - any whole number
 * @returns a function that gives the next number, from 0 up to 1
 */
export function seededNumbers(seed: number): () => number {
  let state = seed;
  return () => {
    state = (state + 0x6d2b79f5) | 0;
    let mixed = Math.imul(state ^ (state >>> 15), 1 | state);
    mixed = (mixed + Math.imul(mixed ^ (mixed >>> 7), 61 | mixed)) ^ mixed;
    return ((mixed ^ (mixed >>> 14)) >>> 0) / 4294967296;
  };
}

/** On which side of the line a-b the point c lies: above 0, below 0, or 0 on the line. */
function sideOf(a: MapPoint, b: MapPoint, c: MapPoint): number {
  return (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x);
}

/**
 * Says whether the line a-b crosses the line c-d.
 *
 * @returns true when they cross between their ends
 */
export function linesCross(a: MapPoint, b: MapPoint, c: MapPoint, d: MapPoint): boolean {
  return sideOf(a, b, c) * sideOf(a, b, d) < 0 && sideOf(c, d, a) * sideOf(c, d, b) < 0;
}

/**
 * Says whether the line a-b runs through a person's room.
 *
 * It runs hundreds of thousands of times for one map, so the quick answers come first and it makes
 * no lists.
 *
 * @param a - one end of the line
 * @param b - the other end
 * @param person - the person who may stand in the way
 * @param gap - the free room the line keeps round them, in map pixels
 * @returns true when the line touches the room
 */
export function lineHitsPerson(
  a: MapPoint,
  b: MapPoint,
  person: PlacedPerson,
  gap: number,
): boolean {
  // Step 1: the line's own box doesn't reach the room, which is true for most people.
  const halfWidth = person.width / 2 + gap;
  if (Math.max(a.x, b.x) < person.x - halfWidth) return false;
  if (Math.min(a.x, b.x) > person.x + halfWidth) return false;
  const halfHeight = person.height / 2 + gap;
  const middle = person.y - person.face / 2 + person.height / 2;
  if (Math.max(a.y, b.y) < middle - halfHeight) return false;
  if (Math.min(a.y, b.y) > middle + halfHeight) return false;
  // Step 2: the line misses the room when all four corners lie on one side of it. The middle's
  // distance to the line says so, against how far the corners stick out toward it.
  const across = b.x - a.x;
  const down = b.y - a.y;
  const distance = Math.abs(across * (middle - a.y) - down * (person.x - a.x));
  return distance <= Math.abs(across) * halfHeight + Math.abs(down) * halfWidth;
}

/**
 * How far two people's rooms overlap, counting some free room between them.
 *
 * @param a - one person
 * @param b - the other
 * @param gap - the free room wanted between them, in map pixels
 * @returns the overlap in map pixels, or 0 when they stand clear
 */
export function overlapOf(a: PlacedPerson, b: PlacedPerson, gap: number): number {
  const across = (a.width + b.width) / 2 + gap - Math.abs(a.x - b.x);
  if (across <= 0) return 0;
  const middleOf = (person: PlacedPerson) => person.y - person.face / 2 + person.height / 2;
  const down = (a.height + b.height) / 2 + gap - Math.abs(middleOf(a) - middleOf(b));
  return down <= 0 ? 0 : Math.min(across, down);
}

/**
 * The angle between two lines that start at the same person.
 *
 * @param from - the person both lines start at
 * @param a - the end of one line
 * @param b - the end of the other
 * @returns the angle in radians, from 0 (on top of each other) to pi
 */
export function angleBetween(from: MapPoint, a: MapPoint, b: MapPoint): number {
  const cross = (a.x - from.x) * (b.y - from.y) - (a.y - from.y) * (b.x - from.x);
  const along = (a.x - from.x) * (b.x - from.x) + (a.y - from.y) * (b.y - from.y);
  return Math.abs(Math.atan2(cross, along));
}
