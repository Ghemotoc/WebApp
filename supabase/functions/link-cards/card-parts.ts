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
  coverColourFor,
  coverTitleSize,
  isLightColour,
  words,
  type CardBrand,
  type CardNode,
  type StoryCardDetails,
} from './cards.ts';
import {
  clampLines,
  cutWithEllipsis,
  fitLine,
  fitQuote,
  fitsOneLine,
  fitTitle,
  fitTitleInLines,
  type FittedLines,
  LINE_HEIGHT,
  LINE_STYLE,
  textWidth,
  type TextStyle,
  type TitleStart,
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
 * the words keep their room (the site card). One cover alone is centred top to bottom, level with
 * the words.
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

/** The raspberry of the main button and of the sign-up card (board .lp-cta, .lpc.rasp). */
export const RASPBERRY = '#CA064B';

/**
 * The card's one call to action, drawn like the site's main button (board .lp-cta, canvas
 * Version 48, Robert, 11 Dec 2026): raspberry with white words, or white with raspberry words on
 * a raspberry card. A picture, not a link: the whole card is the link in a chat. Version 88: 88 px
 * tall, 36 px words, 44 px each side.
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
      height: 88,
      padding: `0 ${BUTTON_SIDE}px`,
      borderRadius: 16,
      background: isOnRaspberry ? cardColours.white : RASPBERRY,
      color: isOnRaspberry ? RASPBERRY : cardColours.white,
      fontWeight: 600,
      fontSize: BUTTON_STYLE.fontSize,
      lineHeight: 1,
    },
    label,
  );
}

/**
 * The card's foot: the call to action, then the short facts beside it (board .lp-foot, .lp-fl,
 * Version 48). The button never shrinks or wraps (P07, Version 50). Facts too long to sit beside
 * it go under it, as on the space card: on one line when they fit, else one fact a line (Version
 * 88's 36 px words made "Anyone can read · members post" lose its second half when the last fact
 * was dropped), else two lines cut at a word with "…".
 *
 * @param label - the call to action's words
 * @param factsLine - the facts joined by " · ", or an empty text for none
 * @param isOnRaspberry - true on a raspberry card
 * @param columnWidth - the room beside the cat (wordsWidthBeside())
 * @returns the foot
 */
export function cardFoot(
  label: string,
  factsLine: string,
  isOnRaspberry = false,
  columnWidth = NARROWEST_WORDS_WIDTH,
): CardNode {
  const button = actionButton(label, isOnRaspberry);
  if (factsLine === '') return box({ alignItems: 'center' }, [button]);
  if (factsFitBeside(label, factsLine, columnWidth)) {
    return box({ alignItems: 'center', gap: FOOT_GAP }, [button, factsWords(factsLine)]);
  }
  return box({ flexDirection: 'column', alignItems: 'flex-start', gap: 20 }, [
    button,
    factsLines(factsUnderLines(factsLine, columnWidth)),
  ]);
}

/**
 * Whether a card's facts sit beside its button on one line (cardFoot()); a card whose facts go
 * under the button has less room above it (the space card then keeps its line to one line).
 *
 * @param label - the call to action's words
 * @param factsLine - the facts joined by " · "
 * @param columnWidth - the room beside the cat
 * @returns true when they sit beside it, or when there are none
 */
export function factsFitBeside(label: string, factsLine: string, columnWidth: number): boolean {
  if (factsLine === '') return true;
  const beside = columnWidth - textWidth(label, BUTTON_STYLE.font, BUTTON_STYLE.fontSize) - BUTTON_SIDES - FOOT_GAP;
  return fitsOneLine(factsLine, FACTS_STYLE, beside);
}

/**
 * The facts under the button: one line when they fit; else one fact a line when there are two
 * and each fits ("Anyone can read" / "members post", never "members" / "post"); else two lines
 * cut at a word with "…".
 *
 * @param factsLine - the facts joined by " · "
 * @param width - the room in pixels
 * @returns the lines
 */
function factsUnderLines(factsLine: string, width: number): string[] {
  if (fitsOneLine(factsLine, FACTS_STYLE, width)) return [factsLine];
  const facts = factsLine.split(' · ');
  if (facts.length === 2 && facts.every((fact) => fitsOneLine(fact, FACTS_STYLE, width))) return facts;
  return clampLines(factsLine, FACTS_STYLE, width, 2);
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

/**
 * The facts under the button, one or two measured lines.
 *
 * @param lines - the lines clampLines() split them into
 * @returns the block
 */
function factsLines(lines: string[]): CardNode {
  return measuredLines(lines, { fontWeight: 600, fontSize: FACTS_STYLE.fontSize, lineHeight: `${FACTS_LINE_HEIGHT}px` });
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

/** The titles drawn by cardTitle(): wordsColumn() lets only these run over the cat's column. */
const titleNodes = new WeakSet<object>();

/**
 * Lines that were measured, drawn one under another exactly as split (no wrapping left to satori,
 * which would break them where the measuring didn't).
 *
 * @param lines - the lines
 * @param style - their CSS
 * @returns the block
 */
function measuredLines(lines: string[], style: Record<string, string | number>): CardNode {
  return box(
    { flexDirection: 'column', ...style },
    lines.map((line) => words({ whiteSpace: 'nowrap' }, line)),
  );
}

/**
 * The big title beside the cover or circle (board .lp-t, P07 "When the words are longer", canvas
 * Version 50): one line at the biggest step that fits, else two balanced lines, else cut at a
 * word with "…" (fitTitle()). A title may run over the cat's column, so its room is the column
 * plus the 170 px the other words keep clear.
 *
 * @param title - the title
 * @param colour - its colour
 * @param columnWidth - the words' width (wordsWidthBeside())
 * @param start - where its sizes start: large (100), normal (84) or sentence (72)
 * @returns the title
 */
export function cardTitle(
  title: string,
  colour: string,
  columnWidth: number = NARROWEST_WORDS_WIDTH,
  start: TitleStart = 'normal',
): CardNode {
  return titleNode(fitTitle(title, columnWidth + CAT_CLEARANCE, start), colour);
}

/**
 * A card's title that the page already breaks into lines (the home page's headline, canvas
 * Version 57): one line when it fits, else the page's own lines (fitTitleInLines()).
 *
 * @param pageLines - the page's lines
 * @param colour - the words' colour
 * @param columnWidth - the words column's width
 * @param start - where its steps start
 * @returns the title
 */
export function cardTitleInLines(
  pageLines: string[],
  colour: string,
  columnWidth: number = NARROWEST_WORDS_WIDTH,
  start: TitleStart = 'normal',
): CardNode {
  return titleNode(fitTitleInLines(pageLines, columnWidth + CAT_CLEARANCE, start), colour);
}

/**
 * Draws fitted title lines in Literata 600 and remembers the node as a title (isTitle()).
 *
 * @param fitted - the size and lines
 * @param colour - the words' colour
 * @returns the title
 */
function titleNode(fitted: FittedLines, colour: string): CardNode {
  const node = measuredLines(fitted.lines, {
    fontFamily: READING_FONT,
    fontWeight: 600,
    fontSize: fitted.fontSize,
    lineHeight: `${fitted.lineHeight}px`,
    letterSpacing: -0.02 * fitted.fontSize,
    color: colour,
  });
  titleNodes.add(node);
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

/** The pink of the quote mark on a deep plum card (board .lp-qm, canvas Version 49). */
export const QUOTE_PINK = '#FF8FBF';
/** The quote mark's size, line and the height of its box (board .lp-qm, Version 88). */
const QUOTE_MARK_SIZE = 160;
const QUOTE_MARK_LINE = 116;
export const QUOTE_MARK_HEIGHT = 76;

/**
 * A quote drawn big (board .lp-q, canvas Version 49, 50 and 88): the pink quote mark, then the
 * words in Literata at 96, 86 or 76 px, broken at the mark nearest their middle (fitQuote()). Like
 * a title, it may run over the cat's column.
 *
 * @param quote - the words, without quotation marks
 * @param colour - their colour
 * @param columnWidth - the words' width (wordsWidthBeside())
 * @returns the quote mark and the quote
 */
export function bigQuote(quote: string, colour: string, columnWidth: number): CardNode[] {
  const fitted = fitQuote(quote, columnWidth + CAT_CLEARANCE);
  // The pink mark (board .lp-qm, Version 88: 160 px), its box kept short so the quote sits close.
  const mark = words(
    {
      fontFamily: READING_FONT,
      fontWeight: 600,
      fontSize: QUOTE_MARK_SIZE,
      lineHeight: `${QUOTE_MARK_LINE}px`,
      height: QUOTE_MARK_HEIGHT,
      color: QUOTE_PINK,
    },
    '\u201C',
  );
  const lines = measuredLines(fitted.lines, {
    fontFamily: READING_FONT,
    fontWeight: 600,
    fontSize: fitted.fontSize,
    lineHeight: `${fitted.lineHeight}px`,
    letterSpacing: -0.02 * fitted.fontSize,
    color: colour,
  });
  titleNodes.add(lines);
  return [mark, lines];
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

/** A line of short facts under a title, such as "by inkwolf": Inter 600 42/52 (board .lp-m, Version 88). */
export const META_LINE_STYLE: TextStyle = { font: 'inter-600', fontSize: 42 };
export const META_LINE_HEIGHT = 52;

/**
 * A line of short facts under a title (board .lp-m): one line, or up to mostLines lines (the
 * chapter card's "<story> · by <writer>", so a long story title doesn't cut the writer's name),
 * cut at a word with "…" when a long story title or name would run past them.
 *
 * @param text - the words
 * @param columnWidth - the words' width
 * @param mostLines - the most lines it may take (1 by default)
 * @returns the line or lines
 */
export function metaLine(text: string, columnWidth: number, mostLines = 1): CardNode {
  const lines = clampLines(text.trim(), META_LINE_STYLE, columnWidth, mostLines);
  return measuredLines(lines, {
    fontWeight: 600,
    fontSize: META_LINE_STYLE.fontSize,
    lineHeight: `${META_LINE_HEIGHT}px`,
  });
}

/**
 * The words beside a story's 300 px cover, clear of the big cat (1056 - 300 - 64 - 170), the
 * narrowest a two-line text sits in, used when a caller doesn't say how wide its column is.
 */
const NARROWEST_WORDS_WIDTH = 522;

/**
 * Two lines of a blurb or a writer's line under the title, cut at a word with "…" after the
 * second (board .lp-l, 44/58 since Version 88; P07 Version 50: measured with the font's own widths),
 * or one line where the card has less room (the space card when its facts go under the button).
 *
 * @param text - the words
 * @param colour - their colour
 * @param columnWidth - the words column's width, when the caller knows it
 * @param mostLines - 2 (the default) or 1
 * @returns the paragraph
 */
export function twoLines(
  text: string,
  colour: string,
  columnWidth = NARROWEST_WORDS_WIDTH,
  mostLines: 1 | 2 = 2,
): CardNode {
  const lines = mostLines === 1 ? clampLines(text.replace(/\s+/gu, ' '), LINE_STYLE, columnWidth, 1) : fitLine(text, columnWidth);
  return measuredLines(lines, {
    fontSize: LINE_STYLE.fontSize,
    lineHeight: `${LINE_HEIGHT}px`,
    color: colour,
  });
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
 * The small capitals line above a card's title (board .lp-k, Version 88: 36/42).
 *
 * @param text - the words
 * @returns the line
 */
export function kicker(text: string): CardNode {
  return words(
    {
      fontWeight: 600,
      fontSize: KICKER_STYLE.fontSize,
      lineHeight: `${KICKER_LINE_HEIGHT}px`,
      letterSpacing: KICKER_STYLE.letterSpacing ?? 0,
      textTransform: 'uppercase',
    },
    text,
  );
}

/** The kicker's type (board .lp-k, Version 88): Inter 600 at 36/42 in capitals, 0.16 em apart. */
const KICKER_STYLE: TextStyle = { font: 'inter-600', fontSize: 36, letterSpacing: 0.16 * 36 };
export const KICKER_LINE_HEIGHT = 42;

/**
 * Whether a kicker fits on one line of a column, measured in capitals with the font's widths, so
 * a card can drop the kicker's second part before it wraps (P07, Version 50).
 *
 * @param text - the kicker's words
 * @param columnWidth - the words' width
 * @returns true when it fits
 */
export function kickerFits(text: string, columnWidth: number): boolean {
  return fitsOneLine(text.trim().toLocaleUpperCase(), KICKER_STYLE, columnWidth);
}

/**
 * A kicker kept to one line: whole when it fits, else cut at a word with "…" (a thread's space
 * name is whatever a member called it). Cards drop a second part first (kickerFits()).
 *
 * @param text - the kicker's words
 * @param columnWidth - the words' width
 * @returns the kicker
 */
export function oneLineKicker(text: string, columnWidth: number): CardNode {
  const trimmed = text.trim();
  if (kickerFits(trimmed, columnWidth)) return kicker(trimmed);
  // Measured in capitals, as drawn; the words keep their own case for the text-transform.
  const cut = cutWithEllipsis(trimmed.toLocaleUpperCase(), KICKER_STYLE, columnWidth);
  const keptLetters = [...cut].length - 1;
  return kicker(`${[...trimmed].slice(0, keptLetters).join('').trimEnd()}…`);
}
