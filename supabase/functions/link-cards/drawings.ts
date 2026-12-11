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
  bigCat,
  cardFoot,
  cardFrame,
  cardTitle,
  COVER_WIDTH,
  coverOf,
  FACE_SIZE,
  factChips,
  kicker,
  READING_FONT,
  storyCover,
  twoLines,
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
  words,
  type CardBrand,
  type CardDetails,
  type CardNode,
  type CardWords,
  type StoryCardDetails,
  type WriterCardDetails,
} from './cards.ts';
import { moreCardAltText, moreCardTree } from './more-drawings.ts';
import { websiteCardAltText, websiteCardTree } from './website-drawings.ts';

/**
 * A story's card (board P02): chips, title, writer, two lines of blurb, then chapters and status,
 * or "For mature readers" for an Adult story.
 *
 * @param details - the story's details
 * @param cardWords - the card's words
 * @param brand - the brand
 * @returns the card
 */
export function storyCard(details: StoryCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  const chips = [
    details.category_slug === null ? null : (cardWords.card.categories[details.category_slug] ?? null),
    details.genre,
    cardWords.card[details.completion],
  ].filter((chip): chip is string => chip !== null && chip !== '');
  const top: CardNode[] = [factChips(chips), cardTitle(details.title, cardColours.ink, true)];
  top.push(words({ fontWeight: 600, fontSize: 34, lineHeight: '40px' }, details.writer));
  if (details.blurb !== null) top.push(twoLines(details.blurb, cardColours.body, wordsWidthBeside(COVER_WIDTH)));
  const isAdult = details.rating === '18_plus';
  // No "0 chapters" on a story whose chapters were all taken down again.
  const footFacts = details.chapter_count > 0 ? [chaptersPhrase(details, cardWords)] : [];
  if (isAdult) footFacts.push(cardWords.card.forMatureReaders);
  // P02: an Adult story's card sits on the Isabelline box colour, the others on lilac.
  const background = isAdult ? cardColours.box : cardColours.lilac;
  return cardFrame(background, cardColours.ink, [
    coverOf(storyCover(details), COVER_WIDTH),
    wordsColumn(top, cardFoot(footFacts.join(' · ')), COVER_WIDTH),
  ], bigCat(brand, false));
}

/**
 * A classic's card (board P03): deep plum, "Classic", title, author and year, then chapters and
 * "Public domain" (the source and licence stay on the page).
 *
 * @param details - the classic's details
 * @param cardWords - the card's words
 * @param brand - the brand
 * @returns the card
 */
export function classicCard(details: StoryCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  const byline = details.year === null ? details.writer : `${details.writer} · ${details.year}`;
  const top: CardNode[] = [
    kicker(cardWords.card.classic),
    cardTitle(details.title, cardColours.white),
    words({ fontWeight: 600, fontSize: 34, lineHeight: '42px' }, byline),
  ];
  const chapters = details.chapter_count > 0 ? [chaptersPhrase(details, cardWords)] : [];
  const footFacts = [...chapters, cardWords.card.publicDomain].join(' · ');
  return cardFrame(cardColours.ink, cardColours.white, [
    coverOf(storyCover(details), COVER_WIDTH),
    wordsColumn(top, cardFoot(footFacts), COVER_WIDTH),
  ], bigCat(brand, true));
}

/**
 * A writer's card (board P03): the initial in a white circle, the name, their line, then their
 * stories and chapters. Never likes, reads or followers (P07).
 *
 * @param details - the writer's details
 * @param cardWords - the card's words
 * @param brand - the brand
 * @returns the card
 */
export function writerCard(details: WriterCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  const initial = Array.from(details.name)[0]?.toLocaleUpperCase(details.language) ?? '';
  const face = box(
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
  const top: CardNode[] = [cardTitle(details.name, cardColours.ink)];
  if (details.line !== null) top.push(twoLines(details.line, cardColours.body, wordsWidthBeside(FACE_SIZE)));
  // Only counts above nought: a new writer's card shows their name and line alone.
  const chips: string[] = [];
  if (details.story_count > 0) chips.push(storiesPhrase(details, cardWords));
  if (details.chapter_count > 0) chips.push(chaptersPhrase(details, cardWords));
  if (chips.length > 0) top.push(factChips(chips));
  const column = wordsColumn(top, cardFoot(''), FACE_SIZE);
  return cardFrame(cardColours.sky, cardColours.ink, [face, column], bigCat(brand, false));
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
  if (details.kind === 'classic') return classicCard(details, cardWords, brand);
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
    return fillIn(cardWords.alt.classic, { title: withoutEndStop(details.title), author: details.writer, site: siteName });
  }
  if (isWebsiteCard(details)) return websiteCardAltText(details, cardWords, siteName);
  if (isStoryCard(details)) {
    const template = details.rating === '18_plus' ? cardWords.alt.matureStory : cardWords.alt.story;
    return fillIn(template, { title: withoutEndStop(details.title), writer: details.writer, site: siteName });
  }
  return moreCardAltText(details, cardWords, siteName);
}
