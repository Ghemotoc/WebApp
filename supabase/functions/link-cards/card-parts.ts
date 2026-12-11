/**
 * The pieces every link preview card is built from (boards P02 to P05, kit .lpc and .lp-*): the
 * frame, a cover, the round icon or face, the words column, chips, the title, two lines of
 * words, the foot and the big cat in the corner. Sizes, colours and fonts are the board kit's
 * (design/boards/newlook/kit/ag.css).
 *
 * Who calls it: drawings.ts (story, classic, writer) and more-drawings.ts (chapter, spaces and
 * threads, the cards that name nothing). What it calls: the shared helpers in cards.ts.
 */
import {
  box,
  CARD_HEIGHT,
  CARD_WIDTH,
  cardColours,
  cardTitleSize,
  coverColourFor,
  coverTitleSize,
  isLightColour,
  words,
  type CardBrand,
  type CardNode,
  type StoryCardDetails,
} from './cards.ts';

/** The card's padding top and bottom, and left and right (board .lpc, canvas Version 46). */
export const CARD_PADDING_Y = 56;
export const CARD_PADDING_X = 72;
/** The tallest the words may run: the card less its padding (board .lp-txt max-height). */
export const WORDS_MAX_HEIGHT = 630 - 2 * CARD_PADDING_Y;

/** The cover's width on a story or classic card (the board's .lp-left .cv, 300 px). */
export const COVER_WIDTH = 300;
/** The circle on a writer's card (board .lp-av, 240 px). */
export const FACE_SIZE = 240;

/** The fonts the drawing loads under these names (index.ts). */
export const READING_FONT = 'Literata';
export const INTERFACE_FONT = 'Inter';

/**
 * The card's frame: its colour, padding and the two columns (board .lpc), with the big cat
 * cropped by its bottom-right corner behind the words when the card has one (canvas Version 47).
 *
 * @param background - the card's colour
 * @param textColour - its words' colour
 * @param children - the left column and the words
 * @param cat - the big cat (bigCat()), or null for a card that carries the wordmark instead
 * @returns the card
 */
export function cardFrame(
  background: string,
  textColour: string,
  children: CardNode[],
  cat: CardNode | null = null,
): CardNode {
  // satori paints in order, so the cat goes first and the words are drawn over it (board
  // .lp-bigcat z-index 0, the words z-index 1). The frame hides the part past its corner.
  const parts = cat === null ? children : [cat, ...children];
  return box(
    {
      position: 'relative',
      overflow: 'hidden',
      width: CARD_WIDTH,
      height: CARD_HEIGHT,
      padding: `${CARD_PADDING_Y}px ${CARD_PADDING_X}px`,
      gap: 64,
      background,
      color: textColour,
      fontFamily: INTERFACE_FONT,
      alignItems: 'center',
    },
    parts,
  );
}

/** What a cover on a card is drawn from: a story's, or a chapter's story's. */
export interface CoverInput {
  title: string;
  rating: StoryCardDetails['rating'];
  cover: StoryCardDetails['cover'];
  /** A classic's author, drawn at the cover's foot; null for a member's story. */
  classicAuthor: string | null;
}

/**
 * A story's cover: its colour (or the plain cover) with the title on the paper label, and the
 * author's name at the foot for a classic (board .cv, .cv b, .cv .by).
 *
 * @param input - the title, rating, cover and a classic's author
 * @param coverWidth - the cover's width (300 px on a story card, 260 px on a chapter card)
 * @returns the cover
 */
export function coverOf(input: CoverInput, coverWidth: number): CardNode {
  const colour = coverColourFor(input);
  const isPlain = colour === null;
  const label = words(
    {
      position: 'absolute',
      left: coverWidth * 0.096,
      right: coverWidth * 0.096,
      top: coverWidth * 1.5 * 0.12,
      padding: `${coverWidth * 0.05}px ${coverWidth * 0.04}px`,
      borderRadius: 4,
      background: isPlain ? cardColours.box : cardColours.label,
      color: cardColours.ink,
      fontFamily: READING_FONT,
      fontWeight: 600,
      fontSize: coverTitleSize(input.title, coverWidth),
      lineHeight: 1.25,
      textAlign: 'center',
    },
    input.title,
  );
  const parts: CardNode[] = [label];
  if (input.classicAuthor !== null) parts.push(coverByline(input.classicAuthor, colour, coverWidth));
  return box(
    {
      position: 'relative',
      width: coverWidth,
      height: coverWidth * 1.5,
      flexShrink: 0,
      borderRadius: 8,
      background: colour ?? cardColours.white,
      border: isPlain ? `1px solid ${cardColours.line}` : 'none',
      boxShadow: '0 18px 40px rgba(42,14,51,0.24)',
    },
    parts,
  );
}

/** Two overlapping covers (board .lp-stack, Version 48): 200 px wide in a 310 × 440 room. */
export const STACK_WIDTH = 310;
const STACK_HEIGHT = 440;
const STACK_COVER_WIDTH = 200;

/**
 * Two covers that overlap, the second forward, 110 px right and 140 px down (board .lp-stack), so
 * the words keep their room (the site card). One cover alone sits at the top left.
 *
 * @param covers - one or two covers to draw
 * @returns the stack
 */
export function coverStack(covers: CoverInput[]): CardNode {
  const placed = covers.slice(0, 2).map((cover, index) =>
    box({ position: 'absolute', left: index === 0 ? 0 : 110, top: index === 0 ? 0 : 140 }, [
      coverOf(cover, STACK_COVER_WIDTH),
    ]),
  );
  return box({ position: 'relative', width: STACK_WIDTH, height: STACK_HEIGHT, flexShrink: 0 }, placed);
}

/**
 * A story's or classic's details as a cover to draw.
 *
 * @param details - the story's details
 * @returns the cover's input
 */
export function storyCover(details: StoryCardDetails): CoverInput {
  const classicAuthor = details.kind === 'classic' ? details.writer : null;
  return { title: details.title, rating: details.rating, cover: details.cover, classicAuthor };
}

/**
 * The author's name at the foot of a classic's cover, dark on a light colour.
 *
 * @param author - the author's name
 * @param colour - the cover's colour, or null for the plain cover
 * @param coverWidth - the cover's width
 * @returns the line
 */
function coverByline(author: string, colour: string | null, coverWidth: number): CardNode {
  const isDark = colour !== null && !isLightColour(colour);
  return words(
    {
      position: 'absolute',
      // The label's own side inset, so a long name never touches the cover's edge.
      left: coverWidth * 0.096,
      right: coverWidth * 0.096,
      bottom: coverWidth * 1.5 * 0.05,
      textAlign: 'center',
      fontWeight: 600,
      fontSize: Math.round(coverWidth * 0.052),
      lineHeight: 1.3,
      color: isDark ? cardColours.white : cardColours.ink,
    },
    author,
  );
}

/** The big cat's width and its height from the quiet cat's SVG viewBox (1094 × 1189). */
export const BIG_CAT_WIDTH = 300;
const BIG_CAT_HEIGHT = Math.round((BIG_CAT_WIDTH * 1189) / 1094);
/** How far the cat runs past the card's right and bottom edges (board .lp-bigcat). */
const BIG_CAT_PAST_RIGHT = 48;
const BIG_CAT_PAST_BOTTOM = 84;
/** The room the words keep clear on their right so no word runs under the cat (board .lp-txt). */
export const CAT_CLEARANCE = 170;

/**
 * The brand: one big quiet cat cropped by the card's bottom-right corner, as on the brand kit's
 * posts (board .lp-bigcat, canvas Version 47, Robert, 11 Dec 2026; it replaces Version 46's small
 * cat in the foot). The revolver cat on light cards, the cream cat on dark ones; the name stays
 * in the alt text.
 *
 * @param brand - the brand
 * @param onDark - true on a dark card, which takes the cream cat
 * @returns the cat, placed by the frame
 */
export function bigCat(brand: CardBrand, onDark: boolean): CardNode {
  return {
    type: 'img',
    props: {
      src: onDark ? brand.markOnDark : brand.mark,
      width: BIG_CAT_WIDTH,
      height: BIG_CAT_HEIGHT,
      style: { position: 'absolute', right: -BIG_CAT_PAST_RIGHT, bottom: -BIG_CAT_PAST_BOTTOM },
    },
  };
}

/** The raspberry of the main button and of the sign-up card (board .lp-cta, .lpc.rasp). */
export const RASPBERRY = '#BA1650';

/**
 * The card's one call to action, drawn like the site's main button (board .lp-cta, canvas
 * Version 48, Robert, 11 Dec 2026): raspberry with white words, or white with raspberry words on
 * a raspberry card. A picture, not a link: the whole card is the link in a chat.
 *
 * @param label - its words
 * @param isOnRaspberry - true on a raspberry card
 * @returns the button
 */
export function actionButton(label: string, isOnRaspberry: boolean): CardNode {
  return box(
    {
      alignItems: 'center',
      flexShrink: 0,
      height: 68,
      padding: '0 32px',
      borderRadius: 14,
      background: isOnRaspberry ? cardColours.white : RASPBERRY,
      color: isOnRaspberry ? RASPBERRY : cardColours.white,
      fontWeight: 600,
      fontSize: 28,
      lineHeight: 1,
    },
    label,
  );
}

/**
 * The card's foot: the call to action, then the short facts beside it, which wrap under it when
 * long (board .lp-foot, .lp-fl, Version 48).
 *
 * @param label - the call to action's words
 * @param factsLine - the facts, or an empty text for none
 * @param isOnRaspberry - true on a raspberry card
 * @returns the foot
 */
export function cardFoot(label: string, factsLine: string, isOnRaspberry = false): CardNode {
  const parts: CardNode[] = [actionButton(label, isOnRaspberry)];
  if (factsLine !== '') parts.push(words({ fontWeight: 600, fontSize: 30, lineHeight: '36px' }, factsLine));
  return box({ alignItems: 'center', gap: 28, flexWrap: 'wrap' }, parts);
}

/** The card's inner width: 1200 px less 72 px padding each side (board .lpc, Version 46). */
export const INNER_WIDTH = CARD_WIDTH - 2 * CARD_PADDING_X;
/** The gap between the left column and the words (board .lpc, 64 px). */
export const COLUMN_GAP = 64;

/**
 * How wide the words run beside a left column: the card's inside less that column and the gap,
 * less the room kept clear of the big cat (canvas Version 47: the words stop 170 px short of the
 * column's right edge, so none runs under the cat in the corner).
 *
 * @param leftWidth - the left column's width (a cover, a circle), or 0 for a card without one
 * @param clearsCat - true (the default) when the card has the big cat
 * @returns the width in pixels
 */
export function wordsWidthBeside(leftWidth: number, clearsCat = true): number {
  const width = leftWidth === 0 ? INNER_WIDTH : INNER_WIDTH - leftWidth - COLUMN_GAP;
  return clearsCat ? width - CAT_CLEARANCE : width;
}

/**
 * The words column: the top block and the foot as one block, centred top to bottom in the room
 * left (board .lp-txt, .lp-top). Its width is set, not left to flex: satori lets a long line of
 * words push a column past the card's edge, which cut a blurb off the first drawings.
 *
 * @param top - the top block's parts
 * @param foot - the foot, or null for none
 * @param leftWidth - the left column's width (a cover, a circle), or 0 for a card without one
 * @param clearsCat - true (the default) to keep the words clear of the big cat
 * @returns the column
 */
export function wordsColumn(top: CardNode[], foot: CardNode | null, leftWidth: number, clearsCat = true): CardNode {
  const width = leftWidth === 0 ? INNER_WIDTH : INNER_WIDTH - leftWidth - COLUMN_GAP;
  // Canvas Version 47: the words stop 170 px short of the column's right edge, so none runs
  // under the cat in the corner.
  const wordsWidth = clearsCat ? width - CAT_CLEARANCE : width;
  // Canvas Version 46: the words and the foot are one block, centred top to bottom so it lines
  // up with the cover, 36 px between them, never taller than the card's inside.
  const parts = [box({ flexDirection: 'column', gap: 16, width: wordsWidth }, top)];
  if (foot !== null) parts.push(box({ width: wordsWidth }, [foot]));
  return box(
    {
      flexDirection: 'column',
      justifyContent: 'center',
      alignSelf: 'center',
      gap: 36,
      width,
      maxHeight: WORDS_MAX_HEIGHT,
      flexShrink: 0,
    },
    parts,
  );
}

/** A title's size and line height in pixels. */
export interface TitleSize {
  fontSize: number;
  lineHeight: number;
}

/** The title sizes from the biggest down (board .lp-t.xl, .lp-t, .lp-t.m, then smaller steps). */
const TITLE_STEPS: TitleSize[] = [
  { fontSize: 100, lineHeight: 104 },
  { fontSize: 84, lineHeight: 90 },
  { fontSize: 72, lineHeight: 78 },
  { fontSize: 64, lineHeight: 70 },
  { fontSize: 56, lineHeight: 62 },
  { fontSize: 48, lineHeight: 54 },
  { fontSize: 40, lineHeight: 46 },
];
/** The smallest step, for a title too long for three lines even then. */
const SMALLEST_TITLE: TitleSize = { fontSize: 40, lineHeight: 46 };

/**
 * The biggest title size, from the one asked for down, at which the title takes at most three
 * lines in its column, so a long title never pushes the words into the card's padding (Mac job BS:
 * a guide's 35-letter title ran to four lines beside the circle). The count is an estimate on the
 * safe side: Literata 600 averages about 0.62 em a letter, and wrapping at words leaves lines
 * about 15% short.
 *
 * @param title - the title
 * @param wanted - the size the card asks for
 * @param columnWidth - the words' width
 * @returns the size
 */
export function fitTitleSize(title: string, wanted: TitleSize, columnWidth: number): TitleSize {
  const steps = TITLE_STEPS.filter((step) => step.fontSize <= wanted.fontSize);
  const fits = steps.find((step) => Math.ceil((title.length * 0.62 * step.fontSize) / (columnWidth * 0.85)) <= 3);
  return fits ?? SMALLEST_TITLE;
}

/**
 * The big title beside the cover or circle (board .lp-t), sized so the whole title fits in at
 * most three lines.
 *
 * @param title - the title
 * @param colour - its colour
 * @param columnWidth - the words' width (wordsWidthBeside())
 * @param wanted - the size the card asks for; by default the size for the title's length
 * @returns the title
 */
export function cardTitle(
  title: string,
  colour: string,
  columnWidth: number = NARROWEST_WORDS_WIDTH,
  wanted: TitleSize = cardTitleSize(title),
): CardNode {
  const { fontSize, lineHeight } = fitTitleSize(title, wanted, columnWidth);
  return words(
    { fontFamily: READING_FONT, fontWeight: 600, fontSize, lineHeight: `${lineHeight}px`, letterSpacing: -0.02 * fontSize, color: colour },
    title,
  );
}

/**
 * A title without the full stop or ellipsis it ends with, so the alt text's own ending follows it
 * cleanly ("A home for writing." → "A home for writing on Example.", not "writing. on Example.").
 *
 * @param title - a story's, chapter's or page's title
 * @returns the title
 */
export function withoutEndStop(title: string): string {
  return title.replace(/[.…]+$/u, '');
}

/**
 * The words beside a story's 300 px cover, clear of the big cat (1056 - 300 - 64 - 170), the
 * narrowest a two-line text sits in, used when a caller doesn't say how wide its column is.
 */
const NARROWEST_WORDS_WIDTH = 522;

/** The two-line text's size (board .lp-l, 36/48 since canvas Version 46). */
const TWO_LINE_SIZE = 36;

/**
 * Cuts a text at a word so it fits about two lines of 36 px Inter in a column, adding "…" when
 * anything was left out (canvas Version 45: "cut at a word"). The count is an estimate on the
 * safe side (Inter averages about 0.55 em a letter; 0.6 is used, as a 0.55 count let the clamp cut
 * an English word); satori's two-line clamp stays behind it as the guard.
 *
 * @param text - the words
 * @param columnWidth - the column's width in pixels
 * @returns the text, whole or cut at a word with "…"
 */
export function cutAtWord(text: string, columnWidth: number): string {
  const lettersALine = Math.floor(columnWidth / (TWO_LINE_SIZE * 0.6));
  const budget = lettersALine * 2 - 2;
  const trimmed = text.trim();
  if (trimmed.length <= budget) return trimmed;
  // The last whole word inside the budget, without a dangling comma or full stop before "…".
  const cut = trimmed.slice(0, budget + 1);
  const lastSpace = cut.lastIndexOf(' ');
  const wordsKept = lastSpace > 0 ? cut.slice(0, lastSpace) : cut.slice(0, budget);
  return `${wordsKept.replace(/[\s,;:.–—-]+$/u, '')}…`;
}

/**
 * Two lines of a blurb or a writer's line, cut at a word with "…" after the second (board .lp-l,
 * 36/48 since canvas Version 46).
 *
 * @param text - the words
 * @param colour - their colour
 * @param columnWidth - the words column's width, when the caller knows it
 * @returns the paragraph
 */
export function twoLines(text: string, colour: string, columnWidth = NARROWEST_WORDS_WIDTH): CardNode {
  return words({ fontSize: 36, lineHeight: '48px', color: colour, lineClamp: 2 }, cutAtWord(text, columnWidth));
}

/**
 * A line icon in a white circle, the left column of a card with no cover (board .lp-circle):
 * 240 px round, a 104 px icon drawn in ink with 1.3 px lines on a 24 px grid. The icon is an SVG
 * picture, so satori draws it as the boards do.
 *
 * @param iconShapes - the icon's SVG shapes (paths and circles) on a 24 × 24 grid
 * @returns the circle
 */
export function iconCircle(iconShapes: string): CardNode {
  const svg =
    `<svg xmlns="http://www.w3.org/2000/svg" width="104" height="104" viewBox="0 0 24 24" fill="none" ` +
    `stroke="${cardColours.ink}" stroke-width="1.3" stroke-linecap="round" stroke-linejoin="round">` +
    `${iconShapes}</svg>`;
  const source = `data:image/svg+xml;base64,${btoa(svg)}`;
  return box(
    {
      width: FACE_SIZE,
      height: FACE_SIZE,
      flexShrink: 0,
      borderRadius: FACE_SIZE / 2,
      background: cardColours.white,
      alignItems: 'center',
      justifyContent: 'center',
    },
    [{ type: 'img', props: { src: source, width: 104, height: 104 } }],
  );
}

/**
 * The small capitals line above a card's title (board .lp-k).
 *
 * @param text - the words
 * @returns the line
 */
export function kicker(text: string): CardNode {
  return words(
    { fontWeight: 600, fontSize: 28, lineHeight: '32px', letterSpacing: 4.48, textTransform: 'uppercase' },
    text,
  );
}

/**
 * A kicker kept to one line, cut at a word with "…" (a thread's "Thread · <space>" names a space a
 * member called anything; Mac job BS saw a long name wrap the kicker). Capitals at 28 px with
 * 0.16 em spacing average about 22 px a letter.
 *
 * @param text - the kicker's words
 * @param columnWidth - the words' width
 * @returns the kicker
 */
export function oneLineKicker(text: string, columnWidth: number): CardNode {
  const budget = Math.floor(columnWidth / 22);
  const trimmed = text.trim();
  if (trimmed.length <= budget) return kicker(trimmed);
  const cut = trimmed.slice(0, budget);
  const lastSpace = cut.lastIndexOf(' ');
  const kept = lastSpace > 0 ? cut.slice(0, lastSpace) : cut;
  return kicker(`${kept.replace(/[\s,;:.·–—-]+$/u, '')}…`);
}
