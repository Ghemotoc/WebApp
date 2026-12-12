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
  cardTitle,
  coverOf,
  FACE_SIZE,
  factsFitBeside,
  iconCircle,
  kicker,
  kickerFits,
  metaLine,
  oneLineKicker,
  twoLines,
  withoutEndStop,
  wordsColumn,
  wordsWidthBeside,
} from './card-parts.ts';
import {
  cardColours,
  countPhrase,
  fillIn,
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
 * A chapter's title: one line at the biggest size that fits, from 84 px down (P07, Version 50).
 *
 * @param title - the chapter's title
 * @param columnWidth - the words' width
 * @returns the title
 */
function chapterTitle(title: string, columnWidth: number): CardNode {
  return cardTitle(title, cardColours.ink, columnWidth);
}

/**
 * A thread's title: a sentence, so its sizes start a step lower, at 72 px (board .lp-t.m, P07).
 *
 * @param title - the thread's title
 * @param columnWidth - the words' width
 * @returns the title
 */
function threadTitle(title: string, columnWidth: number): CardNode {
  return cardTitle(title, cardColours.ink, columnWidth, 'sentence');
}

/**
 * A chapter's card (board P02, sky, canvas Version 48): the story's cover, the chapter's place, its
 * title, the story and writer, then Read chapter beside the minutes. A chapter with no title
 * shows its place as the title.
 *
 * @param details - the chapter's details
 * @param cardWords - the card's words
 * @param brand - the brand
 * @returns the card
 */
export function chapterCard(details: ChapterCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  const width = wordsWidthBeside(CHAPTER_COVER_WIDTH);
  const place = chapterPlace(details, cardWords);
  const top: CardNode[] =
    details.title === null ? [chapterTitle(place, width)] : [kicker(place), chapterTitle(details.title, width)];
  const storyLine = fillIn(cardWords.card.storyBy, { story: details.story_title, writer: details.writer });
  // The story and writer may take two lines, so a long story title never cuts the writer's name.
  top.push(metaLine(storyLine, width, 2));
  const { minutes_one: one, minutes_few: few, minutes_other: other } = cardWords.card;
  const minutes = countPhrase(details.language, { one, few, other }, details.minutes);
  const foot = cardFoot(cardWords.card.actions.readChapter, minutes, false, width);
  const cover = { title: details.story_title, rating: details.rating, cover: details.cover, classicAuthor: null };
  return cardFrame(
    cardColours.sky,
    cardColours.ink,
    [coverOf(cover, CHAPTER_COVER_WIDTH), wordsColumn(top, foot, CHAPTER_COVER_WIDTH)],
    bigCat(brand, false),
  );
}

/**
 * A card with a line icon in a white circle on the left and the words beside it (board P04).
 *
 * @param parts - the colour, icon, words and foot
 * @param brand - the brand
 * @returns the card
 */
function circleCard(
  parts: { background: string; icon: string; top: CardNode[]; foot: CardNode },
  brand: CardBrand,
): CardNode {
  return cardFrame(
    parts.background,
    cardColours.ink,
    [iconCircle(parts.icon), wordsColumn(parts.top, parts.foot, FACE_SIZE)],
    bigCat(brand, false),
  );
}

/**
 * A public space's card (board P04, green, Version 48): "Public space", its name, its description,
 * then Open space beside who may post.
 *
 * @param details - the space's details
 * @param cardWords - the card's words
 * @param brand - the brand
 * @returns the card
 */
export function spaceCard(details: SpaceCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  const width = wordsWidthBeside(FACE_SIZE);
  const top: CardNode[] = [kicker(cardWords.card.publicSpace), cardTitle(details.name, cardColours.ink, width)];
  const posting = details.posting === 'anyone' ? cardWords.card.anyonePosts : cardWords.card.membersPost;
  const openSpace = cardWords.card.actions.openSpace;
  // Who may post goes under the button when it can't sit beside it; the line then keeps to one
  // line, so the words fit the card's height at Version 88's sizes.
  const lineMost = factsFitBeside(openSpace, posting, width) ? 2 : 1;
  if (details.line !== null) top.push(twoLines(details.line, cardColours.body, width, lineMost));
  const foot = cardFoot(openSpace, posting, false, width);
  return circleCard({ background: cardColours.green, icon: icons.people, top, foot }, brand);
}

/**
 * A thread's card (board P04, green, Version 48): "Thread · <space>" on one line, the thread's
 * title and Join the talk. Never a post's words or who wrote it.
 *
 * @param details - the thread's details
 * @param cardWords - the card's words
 * @param brand - the brand
 * @returns the card
 */
export function threadCard(details: ThreadCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  const width = wordsWidthBeside(FACE_SIZE);
  // "Thread · <space>" when it fits on one line; otherwise the space's name alone, so a long name
  // isn't cut after its first word (Mac job BT: "DISCUȚIE · FANTASY…").
  const threadIn = fillIn(cardWords.card.threadIn, { space: details.space_name });
  const kickerText = kickerFits(threadIn, width) ? threadIn : details.space_name;
  const top: CardNode[] = [oneLineKicker(kickerText, width), threadTitle(details.title, width)];
  const foot = cardFoot(cardWords.card.actions.joinTalk, '');
  return circleCard({ background: cardColours.green, icon: icons.reply, top, foot }, brand);
}

/**
 * A card that names nothing (board P04, Version 48): "Private space", "Members only" and Log in to
 * open on the box colour, or "Class", "A class on <site>" and Join class on pink. The same picture
 * serves every private space or class in a language.
 *
 * @param details - the kind and language
 * @param cardWords - the card's words
 * @param brand - the brand
 * @returns the card
 */
export function noNameCard(details: NoNameCardDetails, cardWords: CardWords, brand: CardBrand): CardNode {
  const { card } = cardWords;
  const isClass = details.kind === 'class';
  const width = wordsWidthBeside(FACE_SIZE);
  const title = isClass ? fillIn(card.classTitle, { site: brand.name }) : card.privateSpaceTitle;
  const top: CardNode[] = [
    kicker(isClass ? card.classes : card.privateSpace),
    cardTitle(title, cardColours.ink, width),
    twoLines(isClass ? card.classLine : card.privateSpaceLine, cardColours.body, width),
  ];
  const foot = cardFoot(isClass ? card.actions.joinClass : card.actions.logInToOpen, '');
  const background = isClass ? cardColours.pink : cardColours.box;
  return circleCard({ background, icon: isClass ? icons.graduation : icons.lock, top, foot }, brand);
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
