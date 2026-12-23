/**
 * aboutLines: reads the line-by-line fields of the About us page's sections (bundle ABOUT-3;
 * board v5.8, approved by Robert, 19 Dec 2026, 16:29 UTC: "this page should go next. I am happy
 * with it").
 *
 * Why plain lines: staff edit these blocks in the landing page editor's ordinary text boxes, so
 * the counters, limits and side-by-side languages work as for every other block (the same choice
 * as the Plans page, lib/planBlocks.ts, and the signature sections, lib/signatureLines.ts). One
 * line is one item, its parts split by "|". The formats, which landing_about_problems() in
 * …about3_about_us_rebuild.sql checks before publishing:
 *   mission_values "values"     Title | words | photo | credit     (photo: notebook, journal, road)
 *   name_meanings  "meanings"   Name | meaning | picture           (picture: yarn, fluff, cat, paper)
 *   person_facts   "fact_lines" icon | words
 *   big_numbers    "numbers"    value | words
 *   big_numbers    "sources"    label | https://address
 *   goal_cards     "goals"      goal number | name | words         (goal: 4, 5, 8, 10, 16)
 *   journey        "stops"      icon | when | title | words, and "| now" on today's stop
 *   icon_tiles     "tiles"      icon | title | words
 *   help_band      "ways"       icon | title | words
 * Words may hold **bold** parts (boldParts), as the UN goals' targets do.
 * Who calls it: the About blocks in components/about/. What it calls: planLines() from
 * planBlocks.ts, so every block reads lines the same way.
 */
import { planLines } from './planBlocks';

/** The icons staff can name in a line (Lucide drawings in AboutIcon.tsx). */
export const aboutLineIcons = [
  'pen',
  'chat',
  'book',
  'pin',
  'news',
  'hands',
  'building',
  'bookmark',
  'cap',
  'library',
  'globe',
  'heart',
  'languages',
  'key',
  'no_ai',
  'eye_off',
  'person_check',
  'code',
  'coins',
  'mail',
] as const;
export type AboutLineIcon = (typeof aboutLineIcons)[number];

/** The photos behind the value cards (credited Unsplash photos in public/about/). */
export const aboutValuePhotos = ['notebook', 'journal', 'road'] as const;
export type AboutValuePhoto = (typeof aboutValuePhotos)[number];

/** The cut-out pictures of the name's meanings (public/about/). */
export const aboutMeaningPictures = ['yarn', 'fluff', 'cat', 'paper'] as const;
export type AboutMeaningPicture = (typeof aboutMeaningPictures)[number];

/**
 * The United Nations goals with an official icon in public/about/ (sdg-04.jpg …), used unchanged
 * as the UN's guidelines ask.
 */
export const aboutGoalNumbers = ['4', '5', '8', '10', '16'] as const;
export type AboutGoalNumber = (typeof aboutGoalNumbers)[number];

/** One value card: its title, words, photo and the photo's credit. */
export interface AboutValue {
  title: string;
  words: string;
  photo: AboutValuePhoto;
  credit: string;
}

/** One meaning of the name: its name, what it means and its picture. */
export interface AboutMeaning {
  name: string;
  meaning: string;
  picture: AboutMeaningPicture;
}

/** One line with an icon, a title (empty where the format has none) and words. */
export interface AboutIconLine {
  icon: AboutLineIcon;
  title: string;
  words: string;
}

/** One big number and the words under it. */
export interface AboutNumber {
  value: string;
  words: string;
}

/** One source under the numbers: its label and its https address. */
export interface AboutSource {
  label: string;
  address: string;
}

/** One UN goal card. */
export interface AboutGoal {
  number: AboutGoalNumber;
  name: string;
  words: string;
}

/** One stop on the journey; isNow marks today's stop ("We are here"). */
export interface AboutStop extends AboutIconLine {
  when: string;
  isNow: boolean;
}

/** A piece of words, bold or plain. */
export interface BoldPart {
  text: string;
  isBold: boolean;
}

/**
 * The trimmed parts of every non-empty line of a field.
 *
 * @param words - the field's words
 * @returns one list of parts per line
 */
function partsOfLines(words: string): string[][] {
  return planLines(words).map((line) => line.split('|').map((part) => part.trim()));
}

/**
 * Says whether a value is one of a list, narrowing its type.
 *
 * @param list - the allowed values
 * @param value - the value to check
 * @returns true when the value is in the list
 */
function isOneOf<T extends string>(list: readonly T[], value: string): value is T {
  return (list as readonly string[]).includes(value);
}

/**
 * Reads the value cards. A line with an unknown photo is left out, so the preview never draws a
 * broken card (Publish refuses it anyway).
 *
 * @param words - the "values" field
 * @returns the cards in order
 */
export function parseValues(words: string): AboutValue[] {
  return partsOfLines(words).flatMap(([title = '', cardWords = '', photo = '', credit = '']) =>
    title !== '' && isOneOf(aboutValuePhotos, photo)
      ? [{ title, words: cardWords, photo, credit }]
      : [],
  );
}

/**
 * Reads the name's meanings: "Name | meaning | picture".
 *
 * @param words - the "meanings" field
 * @returns the meanings in order
 */
export function parseMeanings(words: string): AboutMeaning[] {
  return partsOfLines(words).flatMap(([name = '', meaning = '', picture = '']) =>
    name !== '' && isOneOf(aboutMeaningPictures, picture) ? [{ name, meaning, picture }] : [],
  );
}

/**
 * Reads lines with an icon and words: "icon | words" (Meet Robert's facts).
 *
 * @param words - the field's words
 * @returns the lines in order, each with an empty title
 */
export function parseIconFacts(words: string): AboutIconLine[] {
  return partsOfLines(words).flatMap(([icon = '', factWords = '']) =>
    isOneOf(aboutLineIcons, icon) && factWords !== ''
      ? [{ icon, title: '', words: factWords }]
      : [],
  );
}

/**
 * Reads lines with an icon, a title and words: "icon | title | words" (promises, ways to help).
 *
 * @param words - the field's words
 * @returns the lines in order
 */
export function parseIconTiles(words: string): AboutIconLine[] {
  return partsOfLines(words).flatMap(([icon = '', title = '', tileWords = '']) =>
    isOneOf(aboutLineIcons, icon) && title !== '' ? [{ icon, title, words: tileWords }] : [],
  );
}

/**
 * Reads the big numbers: "value | words".
 *
 * @param words - the "numbers" field
 * @returns the numbers in order
 */
export function parseNumbers(words: string): AboutNumber[] {
  return partsOfLines(words).flatMap(([value = '', numberWords = '']) =>
    value !== '' ? [{ value, words: numberWords }] : [],
  );
}

/**
 * Reads the sources: "label | https://address". A line without an https address is left out.
 *
 * @param words - the "sources" field
 * @returns the sources in order
 */
export function parseSources(words: string): AboutSource[] {
  return partsOfLines(words).flatMap(([label = '', address = '']) =>
    label !== '' && /^https:\/\/\S+$/.test(address) ? [{ label, address }] : [],
  );
}

/**
 * Reads the UN goal cards: "goal number | name | words".
 *
 * @param words - the "goals" field
 * @returns the goals in order
 */
export function parseGoals(words: string): AboutGoal[] {
  return partsOfLines(words).flatMap(([number = '', name = '', goalWords = '']) =>
    isOneOf(aboutGoalNumbers, number) && name !== '' ? [{ number, name, words: goalWords }] : [],
  );
}

/**
 * A stop's icon as staff can name it today. Versions saved before 22 Dec 2026 name today's stop
 * "spark"; it became a map pin (Robert, 22 Dec 2026, 20:45 UTC), so those still draw.
 *
 * @param icon - the icon's name as stored
 * @returns the name to draw
 */
function currentIconName(icon: string): string {
  return icon === 'spark' ? 'pin' : icon;
}

/**
 * Reads the journey's stops: "icon | when | title | words", with "| now" after today's stop.
 *
 * @param words - the "stops" field
 * @returns the stops in order
 */
export function parseStops(words: string): AboutStop[] {
  return partsOfLines(words).flatMap(
    ([storedIcon = '', when = '', title = '', stopWords = '', now]) => {
      const icon = currentIconName(storedIcon);
      if (!isOneOf(aboutLineIcons, icon) || title === '') return [];
      return [{ icon, when, title, words: stopWords, isNow: now === 'now' }];
    },
  );
}

/**
 * Splits words into plain and **bold** parts. An unclosed "**" stays as written.
 *
 * @param words - words that may hold **bold** parts
 * @returns the parts in order, empty parts left out
 */
export function boldParts(words: string): BoldPart[] {
  const pieces = words.split('**');
  // An even number of pieces means one "**" has no partner: draw the words as they are.
  if (pieces.length % 2 === 0) return [{ text: words, isBold: false }];
  return pieces
    .map((text, position) => ({ text, isBold: position % 2 === 1 }))
    .filter((part) => part.text !== '');
}

/**
 * The paragraphs of a field, one a line (the founder's story, the help band's words).
 *
 * @param words - the field's words
 * @returns the paragraphs in order
 */
export function paragraphsOf(words: string): string[] {
  return planLines(words);
}

/**
 * The number a big value counts up to, when it is a plain number with an optional short suffix
 * ("28", "754 m"); null for values that don't count ("1 in 3", "2 → 1").
 *
 * @param value - the number as written
 * @returns the number and its suffix, or null
 */
export function countableValue(value: string): { end: number; suffix: string } | null {
  const match = /^(\d{1,7})(\s?[\p{L}.%]{0,6})$/u.exec(value.trim());
  if (match === null) return null;
  return { end: Number(match[1]), suffix: match[2] ?? '' };
}
