/**
 * Turns a story's cast into the relationship map's people, lines and colors (story S1-E17-39,
 * Sasha's drawing, approved by Robert, 31 Dec 2026).
 *
 * - A person is a round face with the name under it. The more people they know, the bigger the
 *   face; the protagonist's is the biggest. On a narrow map everything is a size smaller.
 * - Two people share ONE line, whatever number of relationships they have.
 * - A family shares one face color. It is extra help only: the family lines and the list under the
 *   map say the same (WCAG 2.2, 1.4.1).
 * Who calls it: RelationshipMap, CastDrawing and its parts. What it calls: categoryOf.
 */
import { firstLetterOf } from '@/lib/first-letter';

import type { CharacterRelationship, StoryCharacter } from '../api/characters';

import type { LayoutOrder } from './castLayout';
import type { MapPerson } from './castLayoutGeometry';
import {
  categoryOf,
  relationshipCategories,
  type RelationshipCategory,
} from './relationshipCategories';

/** One line of the map: two people and the kinds of relationship between them. */
export interface MapLine {
  /** The two people's places in the map's list of people. */
  pair: [number, number];
  /** The two people's IDs, in the same order. */
  ids: [string, string];
  /** Each category once, in the order the chips show them. */
  categories: RelationshipCategory[];
}

/** One person as the map draws them. */
export interface MapFace extends MapPerson {
  /** The name in one or two lines, cut with "…" when it is longer. */
  nameLines: string[];
  /** The family's color, from 0 to 4, or null without family on the map. */
  family: number | null;
}

/** Everything the map draws, still without places. */
export interface CastMap {
  faces: MapFace[];
  lines: MapLine[];
  /** The protagonist's place in `faces`, or null. */
  focus: number | null;
}

/** Below this width the map uses the phone's sizes, in pixels. */
export const narrowMapWidth = 600;
/** How many family colors there are; the sixth family takes the first color again. */
export const familyColors = 5;
/** A name takes two lines at most. */
const mostNameLines = 2;
/** A person is a button, so they are never smaller than this (WCAG 2.2, 2.5.8; our own 44 px). */
const smallestButton = 44;
/** The room between the face and the name, and round the name's words. */
export const nameGap = 8;
const namePadding = 8;

/**
 * The sizes on a wide and on a narrow map, in pixels. The letters are the styles type-label (15/20)
 * and type-meta (13/18), which CastPeople draws the names in.
 */
const mapSizes = {
  wide: { protagonist: 76, many: 64, some: 54, few: 46, letter: 15, lineHeight: 20, name: 132 },
  narrow: { protagonist: 64, many: 56, some: 48, few: 42, letter: 13, lineHeight: 18, name: 108 },
} as const;
type MapSizes = (typeof mapSizes)[keyof typeof mapSizes];

/**
 * The characters that go on the map: those in at least one relationship, in the cast's order.
 *
 * @param characterIds - every character
 * @param relationships - every relationship
 * @returns the IDs on the map and the IDs "Not on the map yet"
 */
export function splitMapCast(
  characterIds: string[],
  relationships: CharacterRelationship[],
): { onMap: string[]; offMap: string[] } {
  const linked = new Set(relationships.flatMap((link) => [link.fromId, link.toId]));
  return {
    onMap: characterIds.filter((id) => linked.has(id)),
    offMap: characterIds.filter((id) => !linked.has(id)),
  };
}

/** The sizes for a map of this width. */
function sizesFor(width: number): MapSizes {
  return width < narrowMapWidth ? mapSizes.narrow : mapSizes.wide;
}

/** How wide a letter is, as a part of the letter size: a close guess, the same in every browser. */
function letterWidth(letter: string): number {
  if (/[\u1100-\u11ff\u2e80-\u9fff\uac00-\ud7af\uf900-\ufaff\uff00-\uffef]/.test(letter)) return 1;
  if (/[mwMW@—]/.test(letter)) return 0.9;
  if (/\p{Lu}/u.test(letter)) return 0.7;
  return /[iljtfrI.,'’ ()|!:;-]/.test(letter) ? 0.38 : 0.6;
}

/** The width of a text in pixels, by the guess above. */
function textWidth(text: string, letterSize: number): number {
  return [...text].reduce((sum, letter) => sum + letterWidth(letter), 0) * letterSize;
}

/** Cuts a text with "…" so it fits the width. */
function cutToWidth(text: string, width: number, letterSize: number): string {
  if (textWidth(text, letterSize) <= width) return text;
  const letters = [...text];
  while (letters.length > 1 && textWidth(`${letters.join('')}…`, letterSize) > width) letters.pop();
  return `${letters.join('').trimEnd()}…`;
}

/** Where a name may break: between words, or between two signs of a script without spaces. */
function namePieces(name: string): string[] {
  const words = name.trim().split(/\s+/);
  if (words.length > 1) return words.map((word, index) => (index === 0 ? word : ` ${word}`));
  return /[\u2e80-\u9fff]/.test(name) ? [...name] : words;
}

/**
 * Breaks a name into one or two lines.
 *
 * @param name - the character's name
 * @param width - the widest a line may be, in pixels
 * @param letterSize - the size of the letters, in pixels
 * @returns the lines; the last one ends in "…" when the name is longer
 */
export function nameLinesOf(name: string, width: number, letterSize: number): string[] {
  const lines = [''];
  for (const piece of namePieces(name)) {
    const last = lines.length - 1;
    const longer = `${lines[last]}${piece}`;
    const isFull = lines[last] !== '' && textWidth(longer, letterSize) > width;
    // The last line takes everything that is left, and is cut after.
    if (isFull && lines.length < mostNameLines) lines.push(piece.trimStart());
    else lines[last] = longer;
  }
  return lines.map((line) => cutToWidth(line, width, letterSize));
}

/**
 * One line for each two people who have a relationship. The lines stand in the order of the people,
 * whatever order the relationships come in, so the map stays the same.
 */
function linesBetween(ids: string[], relationships: CharacterRelationship[]): MapLine[] {
  const placeOf = new Map(ids.map((id, index) => [id, index]));
  const found = new Map<string, MapLine>();
  for (const relationship of relationships) {
    const [from, to] = [placeOf.get(relationship.fromId), placeOf.get(relationship.toId)];
    // A relationship with somebody not on the map, or with themselves, has no line.
    if (from === undefined || to === undefined || from === to) continue;
    const pair: [number, number] = from < to ? [from, to] : [to, from];
    const key = pair.join('|');
    const line = found.get(key) ?? {
      pair,
      ids: [ids[pair[0]] as string, ids[pair[1]] as string],
      categories: [],
    };
    const kinds = new Set([...line.categories, categoryOf(relationship.kind)]);
    line.categories = relationshipCategories.filter((category) => kinds.has(category));
    found.set(key, line);
  }
  return [...found.values()].sort((a, b) => a.pair[0] - b.pair[0] || a.pair[1] - b.pair[1]);
}

/**
 * The families on the map: people joined by a line of the family category, the biggest first.
 *
 * @param count - how many people are on the map
 * @param lines - the map's lines
 * @returns each person's color number, or null for people without family
 */
function familyOf(count: number, lines: MapLine[]): (number | null)[] {
  // Step 1: everybody starts alone; each family line joins two groups into one.
  const group = Array.from({ length: count }, (_, index) => index);
  for (const { pair, categories } of lines) {
    if (!categories.includes('family')) continue;
    const [kept, joined] = [group[pair[0]], group[pair[1]]];
    group.forEach((value, index) => {
      if (value === joined) group[index] = kept as number;
    });
  }
  // Step 2: how big each group is; the biggest gets the first color.
  const sizes = new Map<number, number>();
  for (const value of group) sizes.set(value, (sizes.get(value) ?? 0) + 1);
  const families = [...sizes.entries()]
    .filter(([, size]) => size > 1)
    .sort((a, b) => b[1] - a[1])
    .map(([value]) => value);
  return group.map((value) =>
    families.includes(value) ? families.indexOf(value) % familyColors : null,
  );
}

/** How big a face is: the protagonist first, then by how many people they know. */
function faceSize(character: StoryCharacter, knows: number, sizes: MapSizes): number {
  if (character.role === 'protagonist') return sizes.protagonist;
  if (knows >= 6) return sizes.many;
  return knows >= 3 ? sizes.some : sizes.few;
}

/**
 * Builds the map for one width.
 *
 * @param characters - the characters on the map, in the cast's order
 * @param relationships - the story's relationships
 * @param width - the width of the map's box, in pixels
 * @returns the faces, the lines and the protagonist
 */
export function castMapOf(
  characters: StoryCharacter[],
  relationships: CharacterRelationship[],
  width: number,
): CastMap {
  const sizes = sizesFor(width);
  const ids = characters.map((character) => character.id);
  const lines = linesBetween(ids, relationships);
  const families = familyOf(ids.length, lines);
  const faces = characters.map((character, index): MapFace => {
    const knows = lines.filter((line) => line.pair.includes(index)).length;
    const face = faceSize(character, knows, sizes);
    const nameLines = nameLinesOf(character.name, sizes.name, sizes.letter);
    const nameWidth = Math.max(...nameLines.map((line) => textWidth(line, sizes.letter)));
    return {
      id: character.id,
      face,
      width: Math.max(smallestButton, face, Math.ceil(nameWidth) + namePadding),
      height: face + nameGap + nameLines.length * sizes.lineHeight,
      nameLines,
      family: families[index] ?? null,
    };
  });
  const focus = characters.findIndex((character) => character.role === 'protagonist');
  return { faces, lines, focus: focus < 0 ? null : focus };
}

/**
 * What the layout needs to know of a map.
 *
 * @param map - the map
 * @param width - the width of its box, in pixels
 * @returns the order for layoutCast()
 */
export function layoutOrderOf(map: CastMap, width: number): LayoutOrder {
  return {
    people: map.faces.map(({ id, width: room, height, face }) => ({
      id,
      width: room,
      height,
      face,
    })),
    pairs: map.lines.map((line) => line.pair),
    width,
    focus: map.focus,
  };
}

/** Small words a name's initials leave out. */
const smallWords = new Set(['of', 'the']);

/**
 * The letters in a face: the first letters of the first two words, without "of" and "the".
 *
 * @param name - the character's name
 * @returns one or two capital letters
 */
export function faceLettersOf(name: string): string {
  const words = name.trim().split(/\s+/);
  const kept = words.filter((word) => !smallWords.has(word.toLowerCase()));
  return (kept.length === 0 ? words : kept)
    .slice(0, 2)
    .map(firstLetterOf)
    .join('')
    .toLocaleUpperCase();
}
