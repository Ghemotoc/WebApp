/**
 * The colors of a link card that shows a work: a story, a chapter or a classic (Robert, 1 Jan 2027,
 * 18:44 to 20:27 UTC; Sasha's colours_FINAL.json and drawing 128).
 *
 * The card has one color, and its button and cat share a second one. There are two tables:
 * - a story's or chapter's card shows the cover, so the button and the cat mostly take the cover's color
 *   and the card takes one that the cover stands out from;
 * - a classic's card shows no cover, so the card itself takes the cover's color.
 * The words on the button have the card's color. A work with a plain cover keeps one plain card, so its
 * real color never shows.
 *
 * Who calls it: drawings.ts, more-drawings.ts and cover-colour.ts (the names). What it calls:
 * coverColourFor() in cards.ts and the palette in server/link-preview-palette.ts. card-look.test.ts
 * measures every row: 4.5 or more for the words on the card and on the button (WCAG 2.2, 1.4.3).
 */
import { linkPreviewPalette as palette } from '../../../server/link-preview-palette.ts';

import { RASPBERRY, type ButtonLook } from './card-parts.ts';
import { cardColours, coverColourFor, isLightColour, type StoryCardDetails } from './cards.ts';

/** Two paler colors that only these cards use, never a cover. The full yellow and pink are too weak beside them. */
const PALE_YELLOW = '#FFE98A';
const PALE_PINK = '#FFF0FA';

/** A card's color, then the color of its button and cat. */
type ColourPair = readonly [card: string, buttonAndCat: string];

/** The cards that show a cover, by the cover's color. */
const besideCover = {
  ink: [palette.yellow, palette.ink],
  violet: [PALE_YELLOW, palette.violet],
  raspberry: [PALE_PINK, palette.raspberry],
  coral: [palette.ink, palette.coral],
  orange: [palette.ink, palette.orange],
  yellow: [palette.violet, PALE_YELLOW],
  green: [PALE_PINK, palette.green],
  turquoise: [palette.raspberry, cardColours.white],
  sky: [palette.ink, palette.sky],
  blue: [PALE_YELLOW, palette.blue],
  lilac: [palette.ink, palette.lilac],
  pink: [palette.green, PALE_PINK],
} as const satisfies Record<string, ColourPair>;

/** One of the twelve cover colors. */
export type CoverColourName = keyof typeof besideCover;

/** The twelve names; the palette also holds older colors, which no cover takes any more. */
export const coverColourNames = Object.keys(besideCover) as CoverColourName[];

/** A classic's cards, which show no cover, by the cover's color. */
const withoutCover: Record<CoverColourName, ColourPair> = {
  ink: [palette.ink, palette.yellow],
  violet: [palette.violet, PALE_YELLOW],
  raspberry: [palette.raspberry, PALE_PINK],
  coral: [palette.coral, palette.ink],
  orange: [palette.orange, palette.ink],
  yellow: [palette.yellow, palette.ink],
  green: [palette.green, PALE_PINK],
  turquoise: [palette.turquoise, palette.ink],
  sky: [palette.sky, palette.ink],
  blue: [palette.blue, PALE_YELLOW],
  lilac: [palette.lilac, palette.ink],
  pink: [palette.pink, palette.ink],
};

/** The colors one card is drawn in, each as #RRGGBB. */
export interface CardLook {
  /** The card itself. */
  background: string;
  /** The words on the card. */
  words: string;
  /** The button and its words. */
  button: ButtonLook;
  /** The cat in the corner, the same color as the button. */
  cat: string;
}

/** What the colors are taken from. */
type CoverColours = Pick<StoryCardDetails, 'rating' | 'cover'>;

/**
 * A card's colors from its pair.
 *
 * @param pair - the card's color, and the color of its button and cat
 * @returns the card's colors: ink or white words, whichever reads better, and the card's color on the button
 */
function lookOf([background, accent]: ColourPair): CardLook {
  return {
    background,
    words: isLightColour(background) ? cardColours.ink : cardColours.white,
    button: { background: accent, words: background },
    cat: accent,
  };
}

/** The card of a work with a plain cover: the box color, ink words, a raspberry button and cat. */
const plainLook: CardLook = lookOf([cardColours.box, RASPBERRY]);

/**
 * The colors for one cover from one of the two tables.
 *
 * @param table - the table
 * @param details - the work's rating and cover
 * @returns the plain card's colors for a plain cover; ink's row for a color that isn't one of the twelve
 */
function lookFrom(table: Record<CoverColourName, ColourPair>, details: CoverColours): CardLook {
  const coverColour = coverColourFor(details);
  if (coverColour === null) return plainLook;
  return lookOf(table[coverColourNames.find((name) => palette[name] === coverColour) ?? 'ink']);
}

/**
 * The colors of a card that shows its work's cover: a story or a chapter.
 *
 * @param details - the work's rating and cover
 * @returns the card's colors
 */
export function lookBesideCover(details: CoverColours): CardLook {
  return lookFrom(besideCover, details);
}

/**
 * The colors of a classic's card, which shows no cover.
 *
 * @param details - the work's rating and cover
 * @returns the card's colors
 */
export function lookWithoutCover(details: CoverColours): CardLook {
  return lookFrom(withoutCover, details);
}
