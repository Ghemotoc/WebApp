/**
 * The pieces every link preview card is built from (boards P02 to P05, kit .lpc and .lp-*): the
 * frame, a cover, the round icon or face, the words column, the title, two lines of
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
  coverColourFor,
  coverTitleSize,
  isLightColour,
  words,
  type CardBrand,
  type CardNode,
  type StoryCardDetails,
} from './cards.ts';
import {
  fitFacts,
  textWidth,
  type TextStyle,
  wrapWords,
} from './fit.ts';

/** The card's padding top and bottom, and left and right (board .lpc, canvas Version 46). */
export const CARD_PADDING_Y = 56;
export const CARD_PADDING_X = 72;
/**
 * The tallest the words may run (board .lp-txt max-height 560, the third size step of canvas
 * Version 88): a little taller than the card's inside, so the bigger words may reach into the
 * padding. The fitting keeps every card's words within it.
 */
export const WORDS_MAX_HEIGHT = 560;
/** The gap between the words and the foot (board .lp-txt gap, Version 88). */
export const WORDS_FOOT_GAP = 32;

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
 * The cover that a writer uploaded, as the site shows it (StoryCoverArt.tsx): the picture alone, or with
 * the title on the paper label when the writer chose that look ("picture").
 *
 * @param address - the picture as a data: address
 * @param label - the title on its paper label, or null
 * @param coverWidth - the cover's width
 * @returns the cover
 */
function ownCover(address: string, label: CardNode | null, coverWidth: number): CardNode {
  const size = { width: coverWidth, height: coverWidth * 1.5 };
  const picture: CardNode = { type: 'img', props: { src: address, ...size, style: { borderRadius: 8 } } };
  return box(
    { position: 'relative', ...size, flexShrink: 0, borderRadius: 8, boxShadow: '0 18px 40px rgba(42,14,51,0.24)' },
    label === null ? [picture] : [picture, label],
  );
}

/**
 * A story's cover: its colour (or the plain cover) with the title on the paper label, and the
 * author's name at the foot for a classic (board .cv, .cv b, .cv .by).
 *
 * @param input - the title, rating, cover and a classic's author
 * @param coverWidth - the cover's width (300 px on a story card, 260 px on a chapter card)
 * @param titleSize - the title's size when the cover has less room than its own label
 * @returns the cover
 */
export function coverOf(
  input: CoverInput,
  coverWidth: number,
  titleSize = coverTitleSize(input.title, coverWidth),
): CardNode {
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
      fontSize: titleSize,
      lineHeight: 1.25,
      // Both: textAlign centers the lines of a long title, justifyContent a title of one word ("Emma").
      textAlign: 'center',
      justifyContent: 'center',
    },
    input.title,
  );
  // A writer's own picture, unless the cover has to be plain (S1-E18-61).
  if (!isPlain && input.cover.own) {
    return ownCover(input.cover.own.address, input.cover.style === 'picture' ? label : null, coverWidth);
  }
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
/** How far down the second cover starts, over the first one. */
const STACK_DROP = 140;
/** The room for the first cover's title: from its label's top (36 px, 10 px inside) to 6 px above the second cover. */
const BACK_TITLE_HEIGHT = STACK_DROP - 36 - 2 * 10 - 6;
/** A cover's title line: 72.8% of the cover's width (coverTitleSize()). */
const BACK_TITLE_WIDTH = STACK_COVER_WIDTH * 0.728;

/**
 * The title's size on the cover at the back of the stack, small enough that the cover in front
 * never hides a line ("Nils Holgerssons underbara resa", S1-E18-41). Never under 11 px.
 *
 * @param title - the story's title
 * @returns the size in pixels
 */
function backTitleSize(title: string): number {
  let size = coverTitleSize(title, STACK_COVER_WIDTH);
  const heightAt = (fontSize: number) =>
    wrapWords(title, { font: 'literata-600', fontSize }, BACK_TITLE_WIDTH).length * fontSize * 1.25;
  while (size > 11 && heightAt(size) > BACK_TITLE_HEIGHT) size -= 1;
  return size;
}

/**
 * Two covers that overlap, the second forward, 110 px right and 140 px down (board .lp-stack), so
 * the words keep their room (the site card). One cover alone is centred top to bottom, level with
 * the words.
 *
 * @param covers - one or two covers to draw
 * @returns the stack
 */
export function coverStack(covers: CoverInput[]): CardNode {
  const placed = covers.slice(0, 2).map((cover, index) => {
    const isBehind = index === 0 && covers.length >= 2;
    const titleSize = isBehind ? backTitleSize(cover.title) : undefined;
    return box({ position: 'absolute', left: index === 0 ? 0 : 110, top: index === 0 ? 0 : STACK_DROP }, [
      coverOf(cover, STACK_COVER_WIDTH, titleSize),
    ]);
  });
  // One cover alone is only its own 2:3 height, so the frame's centring puts it level with the
  // words; two need the room for the second cover's 140 px drop.
  const height = covers.length >= 2 ? STACK_HEIGHT : STACK_COVER_WIDTH * 1.5;
  return box({ position: 'relative', width: stackWidthOf(covers.length), height, flexShrink: 0 }, placed);
}

/**
 * The stack's width: two covers take the whole room, one cover only its own width, so the words
 * don't sit 174 px away from a lone cover (Mac job BT).
 *
 * @param coverCount - how many covers the stack draws
 * @returns the width in pixels
 */
export function stackWidthOf(coverCount: number): number {
  return coverCount >= 2 ? STACK_WIDTH : STACK_COVER_WIDTH;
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

/** The cream that the dark cards' cat is drawn in (brand/cat-cream.svg). */
const CAT_CREAM = '#F6F0F8';
/** How a data: address of an SVG file starts. */
const SVG_ADDRESS = 'data:image/svg+xml;base64,';

/**
 * The same cat in a color of its own, for a card in a work's colors (Robert, 1 Jan 2027).
 *
 * @param brand - the brand
 * @param colour - the cat's color as #RRGGBB
 * @returns the cat, placed by the frame
 */
export function bigCatIn(brand: CardBrand, colour: string): CardNode {
  // The cream cat is one flat shape, so changing its one color gives a cat in any color.
  const picture = atob(brand.markOnDark.slice(SVG_ADDRESS.length)).replaceAll(CAT_CREAM, colour);
  return bigCat({ ...brand, markOnDark: `${SVG_ADDRESS}${btoa(picture)}` }, true);
}

/** The raspberry of the main button and of the sign-up card (board .lp-cta, .lpc.rasp). */
export const RASPBERRY = '#CA064B';

/** A button's two colors, as #RRGGBB. */
export interface ButtonLook {
  background: string;
  words: string;
}
/** The site's main button: raspberry with white words. */
export const MAIN_BUTTON: ButtonLook = { background: RASPBERRY, words: cardColours.white };
/** The same button on a raspberry card: white with raspberry words. */
export const BUTTON_ON_RASPBERRY: ButtonLook = { background: cardColours.white, words: RASPBERRY };

/**
 * The card's one call to action, drawn like the site's main button (board .lp-cta, canvas
 * Version 48, Robert, 11 Dec 2026). A work's card gives it a color of its own (card-look.ts). A
 * picture, not a link: the whole card is the link in a chat. Version 88: 88 px tall, 36 px words,
 * 44 px each side.
 *
 * @param label - its words
 * @param look - its colors
 * @param fontSize - the words' size (buttonFontSize())
 * @param side - the room at each side of the words
 * @returns the button
 */
export function actionButton(
  label: string,
  look: ButtonLook,
  fontSize = BUTTON_STYLE.fontSize,
  side = BUTTON_SIDE,
): CardNode {
  return box(
    {
      alignItems: 'center',
      flexShrink: 0,
      height: 88,
      padding: `0 ${side}px`,
      borderRadius: 16,
      background: look.background,
      color: look.words,
      fontWeight: 600,
      fontSize,
      lineHeight: 1,
      whiteSpace: 'nowrap',
    },
    label,
  );
}

/**
 * The card's foot: the call to action, then the short facts beside it on the same line (board
 * .lp-foot, .lp-fl). The button never shrinks, wraps or drops; the facts drop last fact first
 * until they fit beside it, and a single fact still too long is cut with "…", or drops when fewer
 * than 12 letters would fit (P07 "How the words fit", canvas Version 96, rule 8).
 *
 * @param label - the call to action's words
 * @param factsLine - the facts joined by " · ", or an empty text for none
 * @param look - the button's colors
 * @param columnWidth - the room beside the cat (wordsWidthBeside())
 * @returns the foot
 */
export function cardFoot(
  label: string,
  factsLine: string,
  look: ButtonLook = MAIN_BUTTON,
  columnWidth = NARROWEST_WORDS_WIDTH,
): CardNode {
  const fontSize = buttonFontSize(label, columnWidth);
  const button = actionButton(label, look, fontSize);
  const facts = fitFacts(factsLine, FACTS_STYLE, roomBesideButton(label, columnWidth, fontSize));
  if (facts === '') return box({ alignItems: 'center' }, [button]);
  return box({ alignItems: 'center', gap: FOOT_GAP }, [button, factsWords(facts)]);
}

/**
 * The size of the button's words: 36 px, smaller only when they would pass the column, so they
 * always stay on one line ("Kostenlos Mitglied werden", S1-E18-41). Never under 26 px.
 *
 * @param label - the call to action's words
 * @param columnWidth - the room beside the cat
 * @returns the size in pixels
 */
function buttonFontSize(label: string, columnWidth: number): number {
  const room = columnWidth - BUTTON_SIDES;
  let fontSize = BUTTON_STYLE.fontSize;
  while (fontSize > 26 && textWidth(label, BUTTON_STYLE.font, fontSize) > room) fontSize -= 2;
  return fontSize;
}

/**
 * The room the facts have beside the button: the column less the button and the gap.
 *
 * @param label - the call to action's words
 * @param columnWidth - the room beside the cat
 * @param fontSize - the size of the button's words
 * @returns the width in pixels
 */
function roomBesideButton(label: string, columnWidth: number, fontSize: number): number {
  return columnWidth - textWidth(label, BUTTON_STYLE.font, fontSize) - BUTTON_SIDES - FOOT_GAP;
}

/** The button's words (Inter 600 36 px) and its 44 px sides (board .lp-cta, Version 88). */
const BUTTON_STYLE: TextStyle = { font: 'inter-600', fontSize: 36 };
const BUTTON_SIDE = 44;
const BUTTON_SIDES = 2 * BUTTON_SIDE;
/** The facts beside the button: Inter 600 36/44 (board .lp-fl, Version 88). */
const FACTS_STYLE: TextStyle = { font: 'inter-600', fontSize: 36 };
const FACTS_LINE_HEIGHT = 44;
const FOOT_GAP = 28;

/**
 * The facts as one unbroken line.
 *
 * @param facts - the facts joined by " · "
 * @returns the line
 */
function factsWords(facts: string): CardNode {
  return words(
    { fontWeight: 600, fontSize: FACTS_STYLE.fontSize, lineHeight: `${FACTS_LINE_HEIGHT}px`, whiteSpace: 'nowrap' },
    facts,
  );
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
  // up with the cover, 32 px between them (Version 88), never taller than 560 px.
  // Canvas Version 50: a title may run over the cat's column; every other line keeps 170 px clear.
  const topParts = top.map((part) => (isTitle(part) ? part : box({ width: wordsWidth }, [part])));
  const parts = [box({ flexDirection: 'column', gap: 16, width }, topParts)];
  if (foot !== null) parts.push(box({ width: wordsWidth }, [foot]));
  return box(
    {
      flexDirection: 'column',
      justifyContent: 'center',
      alignSelf: 'center',
      gap: WORDS_FOOT_GAP,
      width,
      maxHeight: WORDS_MAX_HEIGHT,
      flexShrink: 0,
    },
    parts,
  );
}

/** The titles and quotes drawn by measuredBlock(…, true): wordsColumn() lets only these run over the cat's column. */
const titleNodes = new WeakSet<object>();

/**
 * Lines that were measured, drawn one under another exactly as split (no wrapping left to satori,
 * which would break them where the measuring didn't).
 *
 * @param lines - the lines
 * @param style - their CSS
 * @param runsOverCat - true for a title or a quote, which may run over the cat's column
 * @returns the block
 */
export function measuredBlock(lines: string[], style: Record<string, string | number>, runsOverCat = false): CardNode {
  const node = box(
    { flexDirection: 'column', ...style },
    lines.map((line) => words({ whiteSpace: 'nowrap' }, line)),
  );
  if (runsOverCat) titleNodes.add(node);
  return node;
}

/**
 * Whether a part of the words column is a title, which may run over the cat's column.
 *
 * @param part - a part of the column
 * @returns true for a title
 */
function isTitle(part: CardNode): boolean {
  return typeof part === 'object' && part !== null && titleNodes.has(part);
}

/**
 * The quotation mark of a quote card, large and faint behind the words, so the words sit higher
 * (board .lp-bq, canvas Version 96, Robert, 12 Dec 2026, P02 comment): 720 px Literata, 36 px in
 * from the left and 150 px above the top, in the words' color at 10 %. The frame cuts what runs
 * past its edge; satori paints in order, so it goes before the words.
 *
 * @param colour - the mark's color
 * @returns the mark, placed by the frame
 */
export function backgroundQuoteMark(colour: string): CardNode {
  return words(
    {
      position: 'absolute',
      left: 36,
      top: -150,
      fontFamily: READING_FONT,
      fontWeight: 600,
      fontSize: 720,
      lineHeight: 1,
      color: colour,
      opacity: 0.1,
    },
    '\u201C',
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
 * narrowest column, used when a caller doesn't say how wide its column is.
 */
const NARROWEST_WORDS_WIDTH = 522;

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
