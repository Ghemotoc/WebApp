/**
 * pictureCardLines: reads the Picture cards block, one card a line (S1-E11-92):
 *   Title | words | picture | item ; item ; item
 * The picture is one of pictureCardKinds, a small note drawn with real words beside the card's:
 *   list       the items one under the other
 *   pick       what was typed, then the names to pick from, in bold
 *   direction  one line in italics, as a stage direction is drawn
 * landing_tool_problems() checks the same format before publishing.
 * Who calls it: PictureCardsBlock. What it calls: planLines(), so every block reads lines the same way.
 */
import { planLines } from './planBlocks';

/** The pictures a card can have, the same list as in landing_tool_problems(). */
export const pictureCardKinds = ['list', 'pick', 'direction'] as const;
export type PictureCardKind = (typeof pictureCardKinds)[number];

/** One card. */
export interface PictureCard {
  title: string;
  words: string;
  picture: PictureCardKind;
  items: string[];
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
    const [title = '', body = '', kind = '', items = ''] = line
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
    });
  }
  return cards;
}
