/**
 * The colors of a page's link picture (S1-E18-65; Robert, 2 January 2027: the picture takes the color of
 * the page's hero, and the writing guides take colors of their own; Sasha's table, same day).
 *
 * A page with a hero has the hero's color, with ink words and a raspberry button and cat. A guide has one
 * color for each area. A guide's area without a color yet, and the list of guides, are ink and yellow.
 *
 * Who calls it: page-content.ts and scripts/link-cards/page-pictures.ts. What it calls: the cover palette.
 * page-card.test.ts measures every row: 4.5 or more (WCAG 2.2, 1.4.3).
 */
import { linkPreviewPalette as palette } from '../../../server/link-preview-palette.ts';

import { RASPBERRY } from './card-parts.ts';
import { cardColours } from './cards.ts';

/** The colors one page's picture is drawn in, each as #RRGGBB. */
export interface PageLook {
  /** The picture itself, and the words on the button. */
  background: string;
  /** The title and the line under it. */
  words: string;
  /** The button and the cat. */
  accent: string;
}

/** The hero colors: --card-sky and the others in src/styles/tokens.css (a test compares them). */
export const heroColours = {
  pink: '#FFEAF8',
  yellow: '#FFE98A',
  green: '#DDF7E8',
  sky: '#DFF4FF',
  lilac: '#F6F1FB',
} as const;

/** The name of a hero's color, as a landing page's hero keeps it ("tint"). */
export type HeroTint = keyof typeof heroColours;

const PALE_PINK = '#FFF0FA';

/** The guides' colors by area, under the area's key in the editor. */
export const guideLooks: Readonly<Record<string, PageLook>> = {
  start: { background: palette.green, words: cardColours.white, accent: PALE_PINK },
  characters: { background: palette.raspberry, words: cardColours.white, accent: PALE_PINK },
  'scenes-and-structure': { background: palette.orange, words: palette.ink, accent: palette.ink },
  'serial-writing': { background: palette.turquoise, words: palette.ink, accent: palette.ink },
  'poems-plays-non-fiction': { background: palette.lilac, words: palette.ink, accent: palette.ink },
  'edit-and-share': { background: palette.yellow, words: palette.ink, accent: palette.ink },
};

/** The list of guides, the authors of guides and an area that has no color yet. */
export const otherGuideLook: PageLook = {
  background: palette.ink,
  words: cardColours.white,
  accent: palette.yellow,
};

/**
 * The look of a page with a hero.
 *
 * @param tint - the hero's color as the page keeps it; anything unknown counts as lilac, as on the page
 * @returns the three colors
 */
export function heroLook(tint: unknown): PageLook {
  const isKnown = typeof tint === 'string' && Object.hasOwn(heroColours, tint);
  const background = heroColours[isKnown ? (tint as HeroTint) : 'lilac'];
  return { background, words: cardColours.ink, accent: RASPBERRY };
}

/**
 * The look of a writing guide.
 *
 * @param area - the key of the guide's area, or null
 * @returns the area's colors, or ink and yellow
 */
export function guideLook(area: string | null): PageLook {
  return area !== null && Object.hasOwn(guideLooks, area) ? (guideLooks[area] ?? otherGuideLook) : otherGuideLook;
}
