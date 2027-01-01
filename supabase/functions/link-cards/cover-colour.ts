/**
 * Which of the twelve cover colors a writer's own cover is nearest to (S1-E18-61; Robert, 1 Jan 2027:
 * "it would take the nearest colour we have that dominates their real cover"). Sasha's trial, dom.py,
 * written in TypeScript: the picture's points are put in six groups of alike colors, each group votes
 * for its nearest cover color, and a strong color counts up to twice as much as gray or paper.
 *
 * Who calls it: cover-picture.ts. What it calls: the cover palette in server/link-preview-palette.ts and the
 * twelve names in card-look.ts.
 * Tested by cover-colour.test.ts with six covers that Sasha chose.
 */
import { linkPreviewPalette } from '../../../server/link-preview-palette.ts';

import { coverColourNames, type CoverColourName } from './card-look.ts';

/** A color by its lightness (0 to 100), and how far it goes to red or green and to yellow or blue (CIELAB). */
type Lab = readonly [lightness: number, redGreen: number, yellowBlue: number];

/** How many groups of alike colors a picture is split into. */
const GROUP_COUNT = 6;
/** How often the groups are worked out again; they stand still long before this. */
const ROUNDS = 25;
/** A color weaker than this is gray: a dark one counts as ink, a light one as sky. */
const GRAY_BELOW = 9;
/** From this strength on a color gets its whole vote. */
const FULL_STRENGTH = 40;

/** One part of a color (0 to 255) as an amount of light (0 to 1). */
function lightOf(part: number): number {
  const share = part / 255;
  return share > 0.04045 ? ((share + 0.055) / 1.055) ** 2.4 : share / 12.92;
}

/** The curve that turns an amount of light into what the eye sees (CIELAB). */
function seenAs(light: number): number {
  return light > 0.008856 ? Math.cbrt(light) : 7.787 * light + 16 / 116;
}

/**
 * A color as the eye compares it.
 *
 * @param red - 0 to 255
 * @param green - 0 to 255
 * @param blue - 0 to 255
 * @returns the color in CIELAB
 */
function labOf(red: number, green: number, blue: number): Lab {
  const [r, g, b] = [lightOf(red), lightOf(green), lightOf(blue)];
  const x = seenAs((0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047);
  const y = seenAs(0.2126 * r + 0.7152 * g + 0.0722 * b);
  const z = seenAs((0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883);
  return [116 * y - 16, 500 * (x - y), 200 * (y - z)];
}

/** How strong a color is: 0 for gray. */
function strengthOf([, redGreen, yellowBlue]: Lab): number {
  return Math.hypot(redGreen, yellowBlue);
}

/** The twelve cover colors, ready to compare. */
const coverColours = coverColourNames.map((name) => {
  const [red = 0, green = 0, blue = 0] = [1, 3, 5].map((at) => parseInt(linkPreviewPalette[name].slice(at, at + 2), 16));
  return { name, lab: labOf(red, green, blue) };
});

/** How far apart two colors are. The kind of color (red, blue) counts most, its lightness less. */
function distance(first: Lab, second: Lab): number {
  const [strength, otherStrength] = [strengthOf(first), strengthOf(second)];
  const turn = Math.atan2(first[2], first[1]) - Math.atan2(second[2], second[1]);
  const kind = 2 * Math.sqrt(strength * otherStrength) * Math.sin(turn / 2);
  return ((first[0] - second[0]) * 0.5) ** 2 + ((strength - otherStrength) * 0.3) ** 2 + kind ** 2;
}

/** The cover color nearest to one color. */
function nearestCoverColour(lab: Lab): CoverColourName {
  if (strengthOf(lab) < GRAY_BELOW) return lab[0] < 50 ? 'ink' : 'sky';
  const sorted = coverColours.map(({ name, lab: other }) => ({ name, far: distance(lab, other) }));
  return sorted.reduce((best, next) => (next.far < best.far ? next : best)).name;
}

/** The place of the group whose middle is nearest to a point. */
function nearestGroup(point: Lab, middles: Lab[]): number {
  let [best, bestFar] = [0, Number.POSITIVE_INFINITY];
  middles.forEach((middle, place) => {
    const far = (point[0] - middle[0]) ** 2 + (point[1] - middle[1]) ** 2 + (point[2] - middle[2]) ** 2;
    if (far < bestFar) [best, bestFar] = [place, far];
  });
  return best;
}

/** The middle of some points; the old middle when the group is empty. */
function middleOf(points: Lab[], old: Lab): Lab {
  if (points.length === 0) return old;
  const sum = points.reduce<Lab>((total, point) => [total[0] + point[0], total[1] + point[1], total[2] + point[2]], [0, 0, 0]);
  return [sum[0] / points.length, sum[1] / points.length, sum[2] / points.length];
}

/**
 * Puts points in six groups of alike colors (k-means). It starts from six points spread from dark to
 * light, never from random ones, so the same cover always gets the same color.
 *
 * @param points - the picture's points
 * @returns each group's middle and how many points it holds
 */
function alikeGroups(points: Lab[]): Array<{ middle: Lab; size: number }> {
  const byLightness = [...points].sort((first, second) => first[0] - second[0]);
  let middles = Array.from({ length: GROUP_COUNT }, (_, place): Lab =>
    byLightness[Math.floor((place * (points.length - 1)) / (GROUP_COUNT - 1))] ?? [0, 0, 0]);
  let groups: Lab[][] = [];
  for (let round = 0; round < ROUNDS; round += 1) {
    groups = middles.map(() => []);
    for (const point of points) groups[nearestGroup(point, middles)]?.push(point);
    middles = middles.map((middle, place) => middleOf(groups[place] ?? [], middle));
  }
  return middles.map((middle, place) => ({ middle, size: groups[place]?.length ?? 0 }));
}

/**
 * The cover color that a picture is nearest to.
 *
 * @param pixels - a small copy of the picture, four numbers a point (red, green, blue, solid)
 * @returns the color's name; ink for a picture without points
 */
export function dominantCoverColour(pixels: Uint8Array | Uint8ClampedArray): CoverColourName {
  // Step 1: every point as the eye compares it.
  const points: Lab[] = [];
  for (let at = 0; at + 3 < pixels.length; at += 4) {
    points.push(labOf(pixels[at] ?? 0, pixels[at + 1] ?? 0, pixels[at + 2] ?? 0));
  }
  if (points.length === 0) return 'ink';
  // Step 2: each group votes with its size; a gray group's vote counts half.
  const votes = new Map<CoverColourName, number>();
  for (const { middle, size } of alikeGroups(points)) {
    const name = nearestCoverColour(middle);
    const weight = 0.5 + (Math.min(strengthOf(middle), FULL_STRENGTH) / FULL_STRENGTH) * 0.5;
    votes.set(name, (votes.get(name) ?? 0) + size * weight);
  }
  // Step 3: the color with the most votes.
  return [...votes].reduce((best, next) => (next[1] > best[1] ? next : best))[0];
}
