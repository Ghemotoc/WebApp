/**
 * The pieces every link preview card is built from (boards P02 to P05, kit .lpc and .lp-*): the
 * frame, a cover, the round icon or face, the words column, chips, the title, two lines of
 * words and the foot with the brand. Sizes, colours and fonts are the board kit's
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
export const WORDMARK_FONT = 'Funnel Display';

/**
 * The card's frame: its colour, padding and the two columns (board .lpc).
 *
 * @param background - the card's colour
 * @param textColour - its words' colour
 * @param children - the left column and the words
 * @returns the card
 */
export function cardFrame(background: string, textColour: string, children: CardNode[]): CardNode {
  return box(
    {
      width: CARD_WIDTH,
      height: CARD_HEIGHT,
      padding: `${CARD_PADDING_Y}px ${CARD_PADDING_X}px`,
      gap: 64,
      background,
      color: textColour,
      fontFamily: INTERFACE_FONT,
      alignItems: 'center',
    },
    children,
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

/** The quiet cat's drawing box (its SVG viewBox), so the mark keeps its shape at 72 px tall. */
const MARK_HEIGHT = 72;
const MARK_WIDTH = Math.round((MARK_HEIGHT * 1094) / 1189);

/**
 * The brand mark at the card's bottom right: the quiet cat alone, 72 px tall, with no name
 * (board .lp-brand, canvas Version 46, Robert, 11 Dec 2026). The name stays in the alt text.
 *
 * @param brand - the brand
 * @param onDark - true on a dark card, which takes the cream cat
 * @returns the mark
 */
export function brandMark(brand: CardBrand, onDark: boolean): CardNode {
  return box({ alignItems: 'center', marginLeft: 'auto', flexShrink: 0 }, [
    { type: 'img', props: { src: onDark ? brand.markOnDark : brand.mark, width: MARK_WIDTH, height: MARK_HEIGHT } },
  ]);
}

/**
 * The card's foot: one line of facts and the brand (board .lp-foot, .lp-fl).
 *
 * @param factsLine - the facts, or an empty text
 * @param brand - the brand
 * @param onDark - true on a dark card
 * @returns the foot
 */
export function cardFoot(factsLine: string, brand: CardBrand, onDark: boolean): CardNode {
  return box({ alignItems: 'center', justifyContent: 'space-between', gap: 24, minHeight: 48 }, [
    words({ fontWeight: 600, fontSize: 30, lineHeight: '36px', whiteSpace: 'nowrap' }, factsLine),
    brandMark(brand, onDark),
  ]);
}

/** The card's inner width: 1200 px less 72 px padding each side (board .lpc, Version 46). */
export const INNER_WIDTH = CARD_WIDTH - 2 * CARD_PADDING_X;
/** The gap between the left column and the words (board .lpc, 64 px). */
export const COLUMN_GAP = 64;

/**
 * The words column: the top block centred in the room left, the foot at the bottom (board
 * .lp-txt, .lp-top). Its width is set, not left to flex: satori lets a long line of words push a
 * column past the card's edge, which cut a blurb and the brand off the first drawings.
 *
 * @param top - the top block's parts
 * @param foot - the foot
 * @param leftWidth - the left column's width (a cover, a circle), or 0 for a card without one
 * @returns the column
 */
export function wordsColumn(top: CardNode[], foot: CardNode, leftWidth: number): CardNode {
  const width = leftWidth === 0 ? INNER_WIDTH : INNER_WIDTH - leftWidth - COLUMN_GAP;
  // Canvas Version 46: the words and the foot are one block, centred top to bottom so it lines
  // up with the cover, 36 px between them, never taller than the card's inside.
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
    [box({ flexDirection: 'column', gap: 16, width }, top), foot],
  );
}

/**
 * The chips above a story's title: category, genre and status (board .lp-facts).
 *
 * @param labels - the chips' words
 * @returns the row of chips
 */
export function factChips(labels: string[]): CardNode {
  return box(
    { gap: 12, flexWrap: 'wrap' },
    labels.map((label) =>
      box(
        {
          height: 64,
          padding: '0 22px',
          alignItems: 'center',
          borderRadius: 12,
          background: cardColours.white,
          border: `1px solid ${cardColours.line}`,
          color: cardColours.ink,
          fontWeight: 600,
          fontSize: 28,
        },
        label,
      ),
    ),
  );
}

/**
 * The big title beside the cover (board .lp-t), sized so the whole title fits.
 *
 * @param title - the title
 * @param colour - its colour
 * @param isBelowChips - true when fact chips sit above it (the story card)
 * @returns the title
 */
export function cardTitle(title: string, colour: string, isBelowChips = false): CardNode {
  const sized = cardTitleSize(title);
  // Under fact chips the title is a size down (board .lp-facts ~ .lp-t, 72/78), so the chips,
  // title, writer and blurb still fit the card's height.
  const { fontSize, lineHeight } = isBelowChips && sized.fontSize > 72 ? { fontSize: 72, lineHeight: 78 } : sized;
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
 * The words column beside a story's 300 px cover (1056 - 300 - 64), the narrowest a two-line
 * text sits in, used when a caller doesn't say how wide its column is.
 */
const NARROWEST_WORDS_WIDTH = 692;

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
