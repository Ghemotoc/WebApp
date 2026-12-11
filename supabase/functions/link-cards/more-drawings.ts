/**
 * The card drawings of NEWLOOK-13b part 2: a chapter (board P02, sky), a public space and a
 * thread in one (P04, green), and the two cards that name nothing, a private space (P04, the box
 * colour) and a class (P04, pink), with each card's alt text (P07: every card has one).
 *
 * The P07 rules these drawings keep (the database keeps the rest, link_card_*_details()):
 * - a chapter's card shows no word of its text, and a Young Adult or Adult story's chapter draws
 *   the plain cover;
 * - a space's or thread's card never names who wrote a post or what it says;
 * - a private space or class names nothing: not the space, the school, the teacher or a pupil.
 * Who calls it: drawings.ts (cardTreeFor, cardAltText). What it calls: the pieces in
 * card-parts.ts and the shared helpers in cards.ts.
 */
import {
  bigCat,
  cardFoot,
  cardFrame,
  coverOf,
  FACE_SIZE,
  iconCircle,
  kicker,
  READING_FONT,
  twoLines,
  withoutEndStop,
  wordsColumn,
  wordsWidthBeside,
} from './card-parts.ts';
import {
  cardColours,
  cardTitleSize,
  countPhrase,
  fillIn,
  words,
  type CardBrand,
  type CardNode,
  type CardWords,
  type ChapterCardDetails,
  type NoNameCardDetails,
  type SpaceCardDetails,
  type ThreadCardDetails,
} from './cards.ts';

/** The kinds this file draws. */
export type MoreCardDetails = ChapterCardDetails | SpaceCardDetails | ThreadCardDetails | NoNameCardDetails;

/** The cover's width on a chapter card (board P02, .lp-left .cv at 260 px). */
const CHAPTER_COVER_WIDTH = 260;

/**
 * The line icons of board P04, on a 24 px grid (the same shapes the site's NavIcon draws).
 */
const icons = {
  people:
    '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20c.8-3.5 3.3-5.5 6.5-5.5s5.7 2 6.5 5.5"/>' +
    '<circle cx="17" cy="9" r="2.5"/><path d="M17 14.5c2.4.2 4 1.8 4.5 4.5"/>',
  reply: '<path d="M9 14 4 9l5-5"/><path d="M4 9h10a6 6 0 0 1 6 6v4"/>',
  lock: '<path d="M5 11h14v10H5z"/><path d="M8 11V7a4 4 0 0 1 8 0v4"/>',
  graduation: '<path d="M2 9l10-5 10 5-10 5z"/><path d="M6 11v5c3 2 9 2 12 0v-5"/><path d="M22 9v6"/>',
} as const;

/**
 * Where a chapter sits, as readers see it: "Chapter 15 of 15", "Poem 3", "Prologue".
 *
 * @param details - the chapter's details
 * @param cardWords - the card's words
 * @returns the words
 */
export function chapterPlace(details: ChapterCardDetails, cardWords: CardWords): string {
  const { card } = cardWords;
  if (details.chapter_kind !== 'chapter' || details.kind_number === null) {
    return card.chapterKinds[details.chapter_kind] ?? card.chapterKinds.chapter ?? '';
  }
  const values = { number: details.kind_number, total: details.last_kind_number ?? '' };
  // CALM-6: "of N" only while the writer has marked a last chapter.
  if (details.last_kind_number === null) {
    return fillIn(details.is_poem ? card.poemNumbered : card.chapterNumbered, values);
  }
  return fillIn(details.is_poem ? card.poemOf : card.chapterOf, values);
}

/**
 * The big title's size on a chapter card: the board's 100 px for a short title (.lp-t.xl), the
 * story card's sizes for longer ones.
 *
 * @param title - the chapter's title
 * @returns the title box
 */
function chapterTitle(title: string): CardNode {
  const { fontSize, lineHeight } = title.length <= 16 ? { fontSize: 100, lineHeight: 104 } : cardTitleSize(title);
  return words(
    { fontFamily: READING_FONT, fontWeight: 600, fontSize, lineHeight: `${lineHeight}px`, letterSpacing: -0.02 * fontSize },
    title,
  );
}

/**
 * A thread's title, a size down from a page's (board .lp-t.m, 72 px), smaller when long.
 *
 * @param title - the thread's title
 * @returns the title box
 */
function threadTitle(title: string): CardNode {
  const { fontSize, lineHeight } = title.length <= 48 ? { fontSize: 72, lineHeight: 78 } : cardTitleSize(title);
  return words(
    { fontFamily: READING_FONT, fontWeight: 600, fontSize, lineHeight: `${lineHeight}px`, letterSpacing: -0.02 * fontSize },
    title,
  );
}

/**
 * A page's title on a card with an icon (board .lp-t, sized by cardTitleSize()).
 *
 * @param title - the title
 * @returns the title box
 */
function pageTitle(title: string): CardNode {
  const { fontSize, lineHeight } = cardTitleSize(title);
  return words(
    { fontFamily: READING_FONT, fontWeight: 600, fontSize, lineHeight: `${lineHeight}px`, letterSpacing: -0.02 * fontSize },
    title,
  );
}

/**
 * A chapter's card (board P02, sky): the story's cover, the chapter's place, its title, the story
 * and writer, then minutes and genre. A chapter with no title shows its place as the title.
 *
 * @param details - the chapter's details
 * @param cardWords - the card's words
 * @param brand - the brand
 * @returns the card
 */
export function chapterCard(details: ChapterCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  const place = chapterPlace(details, cardWords);
  const top: CardNode[] = details.title === null ? [chapterTitle(place)] : [kicker(place), chapterTitle(details.title)];
  const storyLine = fillIn(cardWords.card.storyBy, { story: details.story_title, writer: details.writer });
  top.push(words({ fontWeight: 600, fontSize: 34, lineHeight: '42px' }, storyLine));
  const { minutes_one: one, minutes_few: few, minutes_other: other } = cardWords.card;
  const facts = [countPhrase(details.language, { one, few, other }, details.minutes)];
  if (details.genre !== null && details.genre !== '') facts.push(details.genre);
  const cover = { title: details.story_title, rating: details.rating, cover: details.cover, classicAuthor: null };
  return cardFrame(cardColours.sky, cardColours.ink, [
    coverOf(cover, CHAPTER_COVER_WIDTH),
    wordsColumn(top, cardFoot(facts.join(' · ')), CHAPTER_COVER_WIDTH),
  ], bigCat(brand, false));
}

/**
 * A public space's card (board P04, green): its name, its description and who may post.
 *
 * @param details - the space's details
 * @param cardWords - the card's words
 * @param brand - the brand
 * @returns the card
 */
export function spaceCard(details: SpaceCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  const top: CardNode[] = [kicker(cardWords.card.publicSpace), pageTitle(details.name)];
  if (details.line !== null) top.push(twoLines(details.line, cardColours.body, wordsWidthBeside(FACE_SIZE)));
  const posting = details.posting === 'anyone' ? cardWords.card.anyonePosts : cardWords.card.membersPost;
  return cardFrame(cardColours.green, cardColours.ink, [
    iconCircle(icons.people),
    wordsColumn(top, cardFoot(posting), FACE_SIZE),
  ], bigCat(brand, false));
}

/**
 * A thread's card (board P04, green): "Thread in <space>" and the thread's title. Never a post's
 * words or who wrote it.
 *
 * @param details - the thread's details
 * @param cardWords - the card's words
 * @param brand - the brand
 * @returns the card
 */
export function threadCard(details: ThreadCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  const top: CardNode[] = [
    kicker(fillIn(cardWords.card.threadIn, { space: details.space_name })),
    threadTitle(details.title),
  ];
  return cardFrame(cardColours.green, cardColours.ink, [
    iconCircle(icons.reply),
    wordsColumn(top, cardFoot(cardWords.card.publicSpace), FACE_SIZE),
  ], bigCat(brand, false));
}

/**
 * A card that names nothing (board P04): "A private space" on the box colour, or "A class on
 * <site>" on pink. The same picture serves every private space or class in a language.
 *
 * @param details - the kind and language
 * @param cardWords - the card's words
 * @param brand - the brand
 * @returns the card
 */
export function noNameCard(details: NoNameCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  const { card } = cardWords;
  const isClass = details.kind === 'class';
  const title = isClass ? fillIn(card.classTitle, { site: brand.name }) : card.privateSpaceTitle;
  const top: CardNode[] = [
    kicker(isClass ? card.classes : card.together),
    pageTitle(title),
    twoLines(isClass ? card.classLine : card.privateSpaceLine, cardColours.body, wordsWidthBeside(FACE_SIZE)),
  ];
  return cardFrame(isClass ? cardColours.pink : cardColours.box, cardColours.ink, [
    iconCircle(isClass ? icons.graduation : icons.lock),
    wordsColumn(top, cardFoot(''), FACE_SIZE),
  ], bigCat(brand, false));
}

/**
 * The drawing for one of this file's kinds.
 *
 * @param details - what the card shows
 * @param cardWords - the words of the card's language
 * @param brand - the brand
 * @returns the card's tree
 */
export function moreCardTree(details: MoreCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  if (details.kind === 'chapter') return chapterCard(details, cardWords, brand);
  if (details.kind === 'space') return spaceCard(details, cardWords, brand);
  if (details.kind === 'thread') return threadCard(details, cardWords, brand);
  return noNameCard(details, cardWords, brand);
}

/**
 * A sentence's last mark: a thread's title asked as a question keeps its "?", any other gets a
 * full stop, so the alt text reads as two sentences.
 *
 * @param text - the words
 * @returns the words, ending in a stop
 */
function endingWithStop(text: string): string {
  return /[.!?…]$/u.test(text) ? text : `${text}.`;
}

/**
 * The alt text of one of this file's kinds (boards P02 and P04, "Alt text" lines).
 *
 * @param details - what the card shows
 * @param cardWords - the words of the card's language
 * @param siteName - the product name
 * @returns the alt text
 */
export function moreCardAltText(details: MoreCardDetails, cardWords: CardWords, siteName: string): string {
  const { alt } = cardWords;
  switch (details.kind) {
    case 'chapter': {
      const values = {
        chapter: chapterPlace(details, cardWords),
        title: withoutEndStop(details.title ?? ''),
        story: withoutEndStop(details.story_title),
        writer: details.writer,
      };
      return fillIn(details.title === null ? alt.untitledChapter : alt.chapter, values);
    }
    case 'space':
      return fillIn(alt.space, { name: details.name, site: siteName });
    case 'thread':
      return fillIn(alt.thread, { title: endingWithStop(details.title), space: details.space_name });
    case 'class':
      return fillIn(alt.class, { site: siteName });
    default:
      return fillIn(alt.privateSpace, { site: siteName });
  }
}
