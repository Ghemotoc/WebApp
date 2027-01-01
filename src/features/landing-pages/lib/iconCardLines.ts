/**
 * iconCardLines: reads the Icon cards block, one card a line (S1-E20-22, Where to post):
 *   Title | words | icon | tint | link ; link
 * The tint and the links may be left out; a card without a tint takes the plain box color. A link
 * is "Its words > /address", one of our own pages.
 * landing_icon_card_problems() checks the same format before publishing.
 * Who calls it: IconCardsBlock and server/landing-words.ts. What it calls: planLines(), so every block reads lines the same way.
 */
import { landingTints, type LandingTint } from '../../../schemas/landingPages';

import { planLines } from './planBlocks';

/** The icons a card can have, the same list as in landing_icon_card_problems(). */
export const iconCardIcons = [
  'key',
  'eye',
  'chat',
  'tag',
  'text_lines',
  'members',
  // S1-E20-16 (Team up with us): schools, libraries, publishers and sponsors.
  'cap',
  'library',
  'pen',
  'megaphone',
] as const;
export type IconCardIcon = (typeof iconCardIcons)[number];

/** One link of a card. */
export interface IconCardLink {
  name: string;
  address: string;
}

/** One card. */
export interface IconCard {
  title: string;
  words: string;
  icon: IconCardIcon;
  /** The card's tint, or undefined for the plain box color. */
  tint: LandingTint | undefined;
  links: IconCardLink[];
}

/** One of our own pages: "/" once at the start, so a link never leaves the site. */
const ownAddress = /^\/[a-z0-9_-][a-z0-9/_-]*$/;

/**
 * Reads a card's links. One without words or with another address is left out.
 *
 * @param words - "Plays > /c/plays ; …"
 * @returns the links in order
 */
function parseLinks(words: string): IconCardLink[] {
  return words
    .split(';')
    .map((link) => {
      const [name = '', address = ''] = link.split('>').map((part) => part.trim());
      return { name, address };
    })
    .filter((link) => link.name !== '' && ownAddress.test(link.address));
}

/**
 * Reads the cards. A line without a title or with an unknown icon is left out, so the staff
 * preview never draws half a card.
 *
 * @param words - the field's words
 * @returns the cards in order
 */
export function parseIconCards(words: string): IconCard[] {
  const cards: IconCard[] = [];
  for (const line of planLines(words)) {
    const [title = '', body = '', iconName = '', tintName = '', links = ''] = line
      .split('|')
      .map((part) => part.trim());
    const icon = iconCardIcons.find((known) => known === iconName);
    if (title === '' || icon === undefined) continue;
    const tint = landingTints.find((known) => known === tintName);
    cards.push({ title, words: body, icon, tint, links: parseLinks(links) });
  }
  return cards;
}
