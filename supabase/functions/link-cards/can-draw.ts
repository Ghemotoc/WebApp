/**
 * Whether the card fonts hold every letter of a card (NEWLOOK-13b; S1-E5-56).
 *
 * Who calls it: worker.ts, before it draws. What it calls: the fonts' signs in drawable-signs.ts and a
 * website page's words in website-drawings.ts.
 */
import {
  isStoryCard,
  isWebsiteCard,
  type CardDetails,
  type StoryCardDetails,
  type WebsiteCardDetails,
  type WriterCardDetails,
} from './cards.ts';
import { fontsHold } from './drawable-signs.ts';
import { websiteCardTexts } from './website-drawings.ts';

/**
 * The letters the card fonts hold: Inter and Literata in their Latin, Cyrillic, Greek and
 * Vietnamese sets, plus digits, punctuation and joining marks. Anything else (Arabic, Hebrew,
 * Chinese, Japanese, Korean, Devanagari, emoji and so on) would draw as empty boxes.
 */
const drawableText = /^[\p{Script=Latin}\p{Script=Cyrillic}\p{Script=Greek}\p{Script=Common}\p{Script=Inherited}]*$/u;
const pictographs = /\p{Extended_Pictographic}/u;

/**
 * True when every word a card would show is in letters its fonts can draw. A card that fails
 * keeps no picture, and the page keeps today's colour square (DoD: a cover never shows a title
 * cut or garbled; board-fixes row for the scripts a later font set adds).
 *
 * @param details - what the card shows
 * @returns true when the card can be drawn
 */
export function canDrawCard(details: CardDetails): boolean {
  return cardTexts(details).every(
    (text) => drawableText.test(text) && !pictographs.test(text) && fontsHold(text),
  );
}

/**
 * Every word a card draws from its details (the card's own words come from the locale files,
 * which the fonts always hold).
 *
 * @param details - what the card shows
 * @returns the texts
 */
function cardTexts(details: CardDetails): string[] {
  if (details.kind === 'writer') return [details.name, details.line ?? ''];
  if (isStoryCard(details)) return [details.title, details.writer, details.blurb ?? '', details.genre ?? ''];
  // A website page needs its title and button. A line or piece with other letters is left out instead.
  if (isWebsiteCard(details)) return websiteCardTexts(details);
  return moreCardTexts(details);
}

/**
 * The words a chapter, space, thread or no-name card draws from its details.
 *
 * @param details - what the card shows
 * @returns the texts
 */
function moreCardTexts(
  details: Exclude<CardDetails, StoryCardDetails | WriterCardDetails | WebsiteCardDetails>,
): string[] {
  switch (details.kind) {
    case 'chapter':
      return [details.story_title, details.writer, details.title ?? '', details.genre ?? ''];
    case 'space':
      return [details.name];
    case 'thread':
      return [details.title, details.space_name];
    default:
      return [];
  }
}
