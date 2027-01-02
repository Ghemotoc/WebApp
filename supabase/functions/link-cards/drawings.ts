/**
 * The card drawings of NEWLOOK-13b part 1: a story and a classic in their cover's colors (Robert,
 * 1 Jan 2027, card-look.ts) and a writer (P03, sky), each card's alt text (P07: every card has one), and the one place that
 * picks the drawing for any card (the chapter, space, thread and no-name cards of part 2 are in
 * more-drawings.ts, the website's cards of part 3 in website-drawings.ts).
 *
 * Who calls it: worker.ts (cardTreeFor, cardAltText). What it calls: the pieces in card-parts.ts,
 * more-drawings.ts and website-drawings.ts, and the shared helpers in cards.ts.
 */
import {
  bigCat,
  bigCatIn,
  cardFoot,
  cardFrame,
  COVER_WIDTH,
  coverOf,
  FACE_SIZE,
  MAIN_BUTTON,
  READING_FONT,
  storyCover,
  withoutEndStop,
  wordsColumn,
  wordsWidthBeside,
} from './card-parts.ts';
import { lookBesideCover } from './card-look.ts';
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
import { fitsOneLine, QUIET_STYLE } from './fit.ts';
import { moreCardAltText, moreCardTree } from './more-drawings.ts';
import { fittedTop, type TopPart } from './top-fit.ts';
import { websiteCardAltText, websiteCardTree } from './website-drawings.ts';

/**
 * The quiet line of a story or a classic: its genre (or category), then "Ongoing", "Completed" or
 * "Classic" ("Mystery · Ongoing"). An Adult work says "For mature readers" instead of its state, and
 * a historical document says only "Historical text" and "Adult" (HISTDOC-1, board B25).
 *
 * @param details - the work's details
 * @param cardWords - the card's words
 * @param columnWidth - the room the words have
 * @returns the line, marked when its words may never be lost
 */
function quietLine(details: StoryCardDetails, cardWords: CardWords, columnWidth: number): TopPart {
  const { card } = cardWords;
  // Step 1: a historical document names what it is, never its genre or state.
  if (details.historical_document === true) {
    return { kind: 'quiet', text: `${card.historicalDocument} · ${card.adult}`, mustStay: true };
  }
  // Step 2: the genre, else the category.
  const category = details.category_slug === null ? null : (card.categories[details.category_slug] ?? null);
  const kind = details.genre !== null && details.genre !== '' ? details.genre : category;
  // Step 3: too long for one line, an Adult work keeps "For mature readers", any other its genre.
  const isAdult = details.rating === '18_plus';
  const state = stateWords(details, cardWords);
  return { kind: 'quiet', text: joinedOrShorter(kind, state, isAdult, columnWidth), mustStay: isAdult };
}

/**
 * What follows the genre on the quiet line.
 *
 * @param details - the work's details
 * @param cardWords - the card's words
 * @returns "For mature readers", "Classic", "Ongoing" or "Completed"
 */
function stateWords(details: StoryCardDetails, cardWords: CardWords): string {
  if (details.rating === '18_plus') return cardWords.card.forMatureReaders;
  return details.kind === 'classic' ? cardWords.card.classic : cardWords.card[details.completion];
}

/**
 * "Genre · state" when it fits on one line, else the one of the two that matters more.
 *
 * @param kind - the genre or category, or null
 * @param state - the state
 * @param stateMustStay - true when the state may never be lost
 * @param columnWidth - the room
 * @returns the words
 */
function joinedOrShorter(kind: string | null, state: string, stateMustStay: boolean, columnWidth: number): string {
  if (kind === null || kind === '') return state;
  const both = `${kind} · ${state}`;
  if (fitsOneLine(both, QUIET_STYLE, columnWidth)) return both;
  return stateMustStay ? state : kind;
}

/**
 * A story's card (Robert, 1 Jan 2027; drawing 128): its cover, the title, "by" the writer, the quiet
 * line and Start reading. A classic has the same card, with its author and Read free, because that is what
 * sets a classic apart (Robert, 2 Jan 2027; drawing 163). The card takes the colors that go with its cover (card-look.ts).
 * The blurb goes in the page's description instead, where it reads at any size.
 *
 * @param details - the story's details
 * @param cardWords - the card's words
 * @param brand - the brand
 * @returns the card
 */
export function storyCard(details: StoryCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  const width = wordsWidthBeside(COVER_WIDTH);
  const look = lookBesideCover(details);
  // A historical document keeps the card that explains it (HISTDOC-1, board B25).
  const isFreeClassic = details.kind === 'classic' && details.historical_document !== true;
  // Version 94-96: "by @username" (or the pen name) on its own line, which never drops.
  const parts: TopPart[] = [
    // A classic's long title gets smaller before a word is cut (S1-E18-67).
    { kind: 'title', text: details.title, colour: look.words, keepsEveryWord: isFreeClassic },
    { kind: 'writer', text: fillIn(cardWords.card.by, { writer: details.writer }), name: details.writer },
    quietLine(details, cardWords, width),
  ];
  const { startReading, readFree } = cardWords.card.actions;
  // The author stands beside the book already, so a classic's cover leaves the name out (Sasha, 2 Jan 2027).
  const cover = isFreeClassic ? { ...storyCover(details), classicAuthor: null } : storyCover(details);
  const foot = cardFoot(isFreeClassic ? readFree : startReading, '', look.button, width);
  return cardFrame(
    look.background,
    look.words,
    [coverOf(cover, COVER_WIDTH), wordsColumn(fittedTop(parts, width, true), foot, COVER_WIDTH)],
    bigCatIn(brand, look.cat),
  );
}

/**
 * A writer's card (board P03, Version 48; no small label, S1-E18-42): the name, their line, then See stories beside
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
    { kind: 'title', text: details.name, colour: cardColours.ink, start: 'large' },
  ];
  if (details.line !== null) parts.push({ kind: 'line', text: details.line, colour: cardColours.body });
  const top = fittedTop(parts, width, true);
  // Only counts above nought: a new writer's card shows their name and line alone.
  const counts: string[] = [];
  if (details.story_count > 0) counts.push(storiesPhrase(details, cardWords));
  if (details.chapter_count > 0) counts.push(chaptersPhrase(details, cardWords));
  const foot = cardFoot(cardWords.card.actions.seeStories, counts.join(' · '), MAIN_BUTTON, width);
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
    const values = { title: withoutEndStop(details.title), author: details.writer, site: siteName };
    return fillIn(cardWords.alt.classic, values);
  }
  if (isWebsiteCard(details)) return websiteCardAltText(details, cardWords, siteName);
  if (isStoryCard(details)) {
    const template = details.rating === '18_plus' ? cardWords.alt.matureStory : cardWords.alt.story;
    return fillIn(template, { title: withoutEndStop(details.title), writer: details.writer, site: siteName });
  }
  return moreCardAltText(details, cardWords, siteName);
}
