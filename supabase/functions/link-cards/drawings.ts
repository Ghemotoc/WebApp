/**
 * The card drawings of NEWLOOK-13b part 1: a story (board P02, lilac), a classic (P03, deep plum)
 * and a writer (P03, sky), each card's alt text (P07: every card has one), and the one place that
 * picks the drawing for any card (the chapter, space, thread and no-name cards of part 2 are in
 * more-drawings.ts, the website's cards of part 3 in website-drawings.ts).
 *
 * Who calls it: worker.ts (cardTreeFor, cardAltText). What it calls: the pieces in card-parts.ts,
 * more-drawings.ts and website-drawings.ts, and the shared helpers in cards.ts.
 */
import {
  backgroundQuoteMark,
  bigCat,
  cardFoot,
  cardFrame,
  COVER_WIDTH,
  coverOf,
  FACE_SIZE,
  kickerFits,
  READING_FONT,
  storyCover,
  withoutEndStop,
  wordsColumn,
  wordsWidthBeside,
} from './card-parts.ts';
import {
  box,
  cardColours,
  chaptersPhrase,
  fillIn,
  isStoryCard,
  isWebsiteCard,
  storiesPhrase,
  type CardBrand,
  type CardDetails,
  type CardNode,
  type CardWords,
  type StoryCardDetails,
  type WriterCardDetails,
} from './cards.ts';
import { moreCardAltText, moreCardTree } from './more-drawings.ts';
import { openingLine } from './opening-line.ts';
import { fittedTop, type TopPart } from './top-fit.ts';
import { websiteCardAltText, websiteCardTree } from './website-drawings.ts';

/**
 * The kicker of a story's card (board P02, Version 48): its genre (or category), then
 * "For mature readers" on an Adult story, or the story's state otherwise ("Mystery · Ongoing").
 * A historical document says only "Historical text" and "Adult" (HISTDOC-1, board B25).
 *
 * @param details - the story's details
 * @param cardWords - the card's words
 * @param columnWidth - the room beside the cover
 * @returns the kicker's words
 */
function storyKicker(details: StoryCardDetails, cardWords: CardWords, columnWidth: number): string {
  // HISTDOC-1 (board B25): a historical document names what it is, never its genre or state.
  if (details.historical_document === true) return historicalKicker(cardWords, columnWidth).kicker;
  return genreAndStateKicker(details, cardWords, columnWidth);
}

/**
 * The kicker of every story that is not a historical document: genre (or category), then the
 * state, or "For mature readers" on an Adult story (board P02, Version 48).
 *
 * @param details - the story's details
 * @param cardWords - the card's words
 * @param columnWidth - the room beside the cover
 * @returns the kicker's words
 */
function genreAndStateKicker(details: StoryCardDetails, cardWords: CardWords, columnWidth: number): string {
  const category = details.category_slug === null ? null : (cardWords.card.categories[details.category_slug] ?? null);
  const kind = details.genre !== null && details.genre !== '' ? details.genre : category;
  const isAdult = details.rating === '18_plus';
  const state = isAdult ? cardWords.card.forMatureReaders : cardWords.card[details.completion];
  const both = [kind, state].filter((part): part is string => part !== null && part !== '').join(' · ');
  if (kickerFits(both, columnWidth)) return both;
  // Too long for one line (Mac job BT: "FAMILY · FOR MATURE / READERS" wrapped): an Adult story
  // keeps "For mature readers", which must never be lost; any other keeps its genre.
  if (isAdult || kind === null || kind === '') return state;
  return kind;
}

/**
 * A historical document's kicker (HISTDOC-1, board B25): "Historical text · Adult" when the
 * line holds it all; otherwise "Historical text", and "Adult" moves to the foot so it is never
 * lost. ("Historical document" in capitals is wider than the 522 px kicker line, so the card says
 * "Historical text"; the reader's gate keeps the board's words.)
 *
 * @param cardWords - the card's words
 * @param columnWidth - the room beside the cover
 * @returns the kicker and whether "Adult" goes in the foot instead
 */
function historicalKicker(cardWords: CardWords, columnWidth: number): { kicker: string; adultInFoot: boolean } {
  const both = `${cardWords.card.historicalDocument} · ${cardWords.card.adult}`;
  if (kickerFits(both, columnWidth)) return { kicker: both, adultInFoot: false };
  return { kicker: cardWords.card.historicalDocument, adultInFoot: true };
}

/**
 * A story's card (board P02, canvas Version 48): genre and state, the title, "by" the writer, then
 * Start reading with the chapters beside it. The blurb goes in the page's description instead,
 * where it reads at any size. An Adult story's card says "For mature readers" and gives its state
 * in the foot.
 *
 * @param details - the story's details
 * @param cardWords - the card's words
 * @param brand - the brand
 * @returns the card
 */
export function storyCard(details: StoryCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  const width = wordsWidthBeside(COVER_WIDTH);
  // Version 94-96: "by @username" (or the pen name) on its own line, which never drops.
  const parts: TopPart[] = [
    { kind: 'kicker', text: storyKicker(details, cardWords, width) },
    { kind: 'title', text: details.title, colour: cardColours.ink },
    { kind: 'writer', text: fillIn(cardWords.card.by, { writer: details.writer }), name: details.writer },
  ];
  const top = fittedTop(parts, width, true);
  const isAdult = details.rating === '18_plus';
  // No "0 chapters" on a story whose chapters were all taken down again.
  const footFacts = details.chapter_count > 0 ? [chaptersPhrase(details, cardWords)] : [];
  // HISTDOC-1: "Adult" leads the foot when the kicker had no room for it.
  if (details.historical_document === true && historicalKicker(cardWords, width).adultInFoot) {
    footFacts.unshift(cardWords.card.adult);
  } else if (isAdult) {
    footFacts.push(cardWords.card[details.completion]);
  }
  const foot = cardFoot(cardWords.card.actions.startReading, footFacts.join(' · '), false, width);
  // P02: an Adult story's card sits on the Isabelline box colour, the others on lilac.
  const background = isAdult ? cardColours.box : cardColours.lilac;
  return cardFrame(
    background,
    cardColours.ink,
    [coverOf(storyCover(details), COVER_WIDTH), wordsColumn(top, foot, COVER_WIDTH)],
    bigCat(brand, false),
  );
}

/**
 * A classic's card (board P03, canvas Version 49, Robert, 11 Dec 2026): no cover; on deep plum,
 * the pink quote mark and the work's opening line big in white, then its title, then "by Author"
 * on its own line (Version 98, Robert, 12 Dec 2026, as with "by @writer"; the author is never
 * cut), then Read free; the cream cat in the corner. A classic whose first chapter has no prose to
 * quote shows its title big in the quote's place, then "by Author".
 *
 * @param details - the classic's details
 * @param cardWords - the card's words
 * @param brand - the brand
 * @returns the card
 */
export function classicCard(details: StoryCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  const width = wordsWidthBeside(0);
  const opening = openingLine(details.opening);
  const byAuthor: TopPart = { kind: 'source', text: fillIn(cardWords.card.by, { writer: details.writer }), whole: true };
  const parts: TopPart[] =
    opening === null
      ? [
          { kind: 'kicker', text: cardWords.card.classic },
          { kind: 'title', text: details.title, colour: cardColours.white },
          byAuthor,
        ]
      : [
          { kind: 'quote', text: opening, colour: cardColours.white },
          { kind: 'source', text: details.title },
          byAuthor,
        ];
  const foot = cardFoot(cardWords.card.actions.readFree, '', false, width);
  const column = wordsColumn(fittedTop(parts, width, true), foot, 0);
  // Version 96: the quotation mark sits large and faint behind the quote.
  const children = opening === null ? [column] : [backgroundQuoteMark(), column];
  return cardFrame(cardColours.ink, cardColours.white, children, bigCat(brand, true));
}

/**
 * A writer's card (board P03, Version 48): "Writer", the name, their line, then See stories beside
 * their stories and chapters. Never likes, reads or followers (P07).
 *
 * @param details - the writer's details
 * @param cardWords - the card's words
 * @param brand - the brand
 * @returns the card
 */
export function writerCard(details: WriterCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  const width = wordsWidthBeside(FACE_SIZE);
  const parts: TopPart[] = [
    { kind: 'kicker', text: cardWords.card.writer },
    { kind: 'title', text: details.name, colour: cardColours.ink, start: 'large' },
  ];
  if (details.line !== null) parts.push({ kind: 'line', text: details.line, colour: cardColours.body });
  const top = fittedTop(parts, width, true);
  // Only counts above nought: a new writer's card shows their name and line alone.
  const counts: string[] = [];
  if (details.story_count > 0) counts.push(storiesPhrase(details, cardWords));
  if (details.chapter_count > 0) counts.push(chaptersPhrase(details, cardWords));
  const foot = cardFoot(cardWords.card.actions.seeStories, counts.join(' · '), false, width);
  return cardFrame(
    cardColours.sky,
    cardColours.ink,
    [writerFace(details), wordsColumn(top, foot, FACE_SIZE)],
    bigCat(brand, false),
  );
}


/**
 * The writer's initial in a white circle (board .lp-av).
 *
 * @param details - the writer's details
 * @returns the circle
 */
function writerFace(details: WriterCardDetails): CardNode {
  // A writer without a pen name is named "@username" (Version 94): the circle shows the name's
  // first letter, not the "@".
  const initial = Array.from(details.name.replace(/^@/u, ''))[0]?.toLocaleUpperCase(details.language) ?? '';
  return box(
    {
      width: FACE_SIZE,
      height: FACE_SIZE,
      flexShrink: 0,
      borderRadius: FACE_SIZE / 2,
      background: cardColours.white,
      border: `5px solid ${cardColours.ink}`,
      alignItems: 'center',
      justifyContent: 'center',
      fontFamily: READING_FONT,
      fontWeight: 600,
      fontSize: 116,
      color: cardColours.ink,
    },
    initial,
  );
}

/**
 * The drawing for one card's details.
 *
 * @param details - what the card shows
 * @param cardWords - the words of the card's language
 * @param brand - the brand
 * @returns the card's tree
 */
export function cardTreeFor(details: CardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  if (details.kind === 'writer') return writerCard(details, cardWords, brand);
  if (isWebsiteCard(details)) return websiteCardTree(details, cardWords, brand);
  if (!isStoryCard(details)) return moreCardTree(details, cardWords, brand);
  // HISTDOC-1 (board B25): a historical document gets the story card (plain cover, title,
  // "Historical document · Adult"), never the classic card's quote.
  if (details.kind === 'classic' && details.historical_document !== true) return classicCard(details, cardWords, brand);
  return storyCard(details, cardWords, brand);
}

/**
 * The card's alt text (board P02/P03 "Alt text" lines), without the user ID or any number that
 * moves fast.
 *
 * @param details - what the card shows
 * @param cardWords - the words of the card's language
 * @param siteName - the product name
 * @returns the alt text
 */
export function cardAltText(details: CardDetails, cardWords: CardWords, siteName: string): string {
  if (details.kind === 'writer') {
    const stories = storiesPhrase(details, cardWords);
    return fillIn(cardWords.alt.writer, { name: details.name, site: siteName, stories });
  }
  if (details.kind === 'classic') {
    // Canvas Version 49: the quote, then where it is from ("“Marley was dead: to begin with.” From …").
    const opening = openingLine(details.opening);
    const values = { title: withoutEndStop(details.title), author: details.writer, site: siteName, quote: opening ?? '' };
    return fillIn(opening === null ? cardWords.alt.classic : cardWords.alt.classicQuote, values);
  }
  if (isWebsiteCard(details)) return websiteCardAltText(details, cardWords, siteName);
  if (isStoryCard(details)) {
    const template = details.rating === '18_plus' ? cardWords.alt.matureStory : cardWords.alt.story;
    return fillIn(template, { title: withoutEndStop(details.title), writer: details.writer, site: siteName });
  }
  return moreCardAltText(details, cardWords, siteName);
}
