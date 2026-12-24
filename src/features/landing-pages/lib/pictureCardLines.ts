/**
 * pictureCardLines: reads the Picture cards block, one card a line (S1-E11-92):
 *   Title | words | picture | item ; item ; item | tint
 * The tint may be left out: the cards then take turns (PictureCardsBlock).
 * The picture is one of pictureCardKinds, a small note drawn with real words beside the card's:
 *   list       the items one under the other
 *   checks     the same with a tick before each item (S1-E11-99)
 *   pick       what was typed, then the names to pick from, in bold
 *   direction  one line in italics, as a stage direction is drawn
 *   cover      a story's cover with the item as its title (S1-E11-93)
 *   message    a notification: the first item in bold, the next under it (S1-E11-93)
 *   devices    the items beside a phone, a tablet and a laptop (S1-E11-93)
 *   byline     the first item small, the second large under it (S1-E11-93)
 *   link       a sentence with [[a name]] in it, then how it was typed (S1-E11-97)
 *   search     what was typed, then each result and where it is (S1-E11-97)
 *   series     up to three covers, the items as their titles (S1-E11-97)
 *   tags       short words side by side, such as moods (S1-E11-94)
 *   clock      a time, then the words under it, beside a moon (S1-E11-94)
 *   lock       a word beside a padlock (S1-E11-95)
 *   flag       a word beside the report flag (S1-E11-95)
 * landing_tool_problems() checks the same format before publishing.
 * Who calls it: PictureCardsBlock and the picture cards' notes. What it calls: planLines(), so every block reads lines the same way.
 */
import { landingTints, type LandingTint } from '../../../schemas/landingPages';

import { planLines } from './planBlocks';

/** The pictures a card can have, the same list as in landing_tool_problems(). */
export const pictureCardKinds = [
  'list',
  'checks',
  'pick',
  'direction',
  'cover',
  'message',
  'devices',
  'byline',
  'link',
  'search',
  'series',
  'tags',
  'clock',
  'lock',
  'flag',
] as const;
export type PictureCardKind = (typeof pictureCardKinds)[number];

/** One card. */
export interface PictureCard {
  title: string;
  words: string;
  picture: PictureCardKind;
  items: string[];
  /** The card's own tint, or undefined when it takes its turn. */
  tint: LandingTint | undefined;
}

/**
 * Reads the cards. A line without a title or with an unknown picture is left out, so the staff
 * preview never draws half a card.
 *
 * @param words - the field's words
 * @returns the cards in order
 */
export function parsePictureCards(words: string): PictureCard[] {
  const cards: PictureCard[] = [];
  for (const line of planLines(words)) {
    const [title = '', body = '', kind = '', items = '', tintName = ''] = line
      .split('|')
      .map((part) => part.trim());
    const picture = pictureCardKinds.find((known) => known === kind);
    if (title === '' || picture === undefined) continue;
    cards.push({
      title,
      words: body,
      picture,
      items: items
        .split(';')
        .map((item) => item.trim())
        .filter((item) => item !== ''),
      tint: landingTints.find((known) => known === tintName),
    });
  }
  return cards;
}

/** A piece of a sentence: plain words, or the name between [[ and ]]. */
export interface NamePiece {
  words: string;
  isName: boolean;
}

/**
 * Splits a sentence at its [[names]], as the planner does with a note's links.
 *
 * @param sentence - "Is [[Mara Rus]] ever wrong?"
 * @returns the pieces in order, the brackets gone
 */
export function splitNameMarks(sentence: string): NamePiece[] {
  // The split keeps what stands between the brackets at every second place.
  return sentence
    .split(/\[\[(.+?)\]\]/)
    .map((words, place) => ({ words, isName: place % 2 === 1 }))
    .filter((piece) => piece.words !== '');
}
