/**
 * The link picture of a page of the website (S1-E18-65; Robert, 2 January 2027; Sasha's picture 162):
 * the color of the page's hero, its own title, one line, its button and the cat, with a piece of the page
 * at the left when it has one.
 *
 * Who calls it: website-drawings.ts (pages from the staff editor) and
 * scripts/link-cards/draw-page-pictures.ts (the app's own pages). What it calls: page-fit.ts for the
 * sizes, page-pieces.ts for the piece and card-parts.ts for the frame and the cat.
 */
import { actionButton, bigCatIn, cardFrame, INTERFACE_FONT, READING_FONT, RASPBERRY } from './card-parts.ts';
import { box, words, type CardBrand, type CardNode } from './cards.ts';
import {
  ACCENT_SPACING,
  fitPage,
  fitPageButton,
  INSIDE_HEIGHT,
  LINE_GAP,
  LINE_LEADING,
  narrowColumn,
  TITLE_LEADING,
  TITLE_PULL_UP,
  TITLE_SPACING,
  titleSpace,
  wideColumn,
  type PageColumn,
  type TitleLine,
} from './page-fit.ts';
import type { PageLook } from './page-look.ts';
import { pieceNode, type PagePiece } from './page-pieces.ts';

/** What a page's picture shows. */
export interface PageCard {
  look: PageLook;
  /** The page's visible h1, whole. More than one text when the page breaks it into lines (home). */
  title: string[];
  /** The colored end of the h1, in raspberry italics, or an empty text. */
  titleAccent: string;
  /** The first whole sentence under the h1, or an empty text. */
  line: string;
  button: string;
  piece: PagePiece | null;
}

/**
 * The words of a title, with the colored end marked.
 *
 * @param card - the page's picture
 * @returns the lines; the colored end is a line of its own when the page breaks the title itself
 */
function titleWords(card: PageCard): TitleLine[] {
  const wordsOf = (text: string, isAccent: boolean) =>
    text
      // A space that doesn't break keeps the French "?" with its word.
      .split(/[ \t\r\n]+/u)
      .filter((word) => word !== '')
      .map((word) => ({ text: word, isAccent }));
  const lines = card.title.map((text) => wordsOf(text, false));
  const accent = wordsOf(card.titleAccent, true);
  if (accent.length === 0) return lines;
  if (lines.length > 1) return [...lines, accent];
  return [[...(lines[0] ?? []), ...accent]];
}

/**
 * One line of the title, word by word, because a line may hold upright and italic words.
 *
 * @param line - the words
 * @param size - the title's size
 * @returns the line
 */
function titleLineNode(line: TitleLine, size: number): CardNode {
  return box(
    { gap: titleSpace(size) },
    line.map(({ text, isAccent }) =>
      words(
        isAccent
          ? { fontStyle: 'italic', color: RASPBERRY, letterSpacing: ACCENT_SPACING * size }
          : { letterSpacing: TITLE_SPACING * size },
        text,
      ),
    ),
  );
}

/**
 * The title, the line under it and the button, from the top of the picture to its foot.
 *
 * @param card - the page's picture
 * @param column - where the words stand
 * @returns the column
 */
function wordsNode(card: PageCard, column: PageColumn): CardNode {
  const fitted = fitPage(titleWords(card), card.line, column);
  const title = box(
    {
      flexDirection: 'column',
      marginTop: -TITLE_PULL_UP,
      fontFamily: READING_FONT,
      fontWeight: 600,
      fontSize: fitted.titleSize,
      lineHeight: TITLE_LEADING,
    },
    fitted.titleLines.map((line) => titleLineNode(line, fitted.titleSize)),
  );
  const line = box(
    {
      flexDirection: 'column',
      marginTop: LINE_GAP,
      fontFamily: INTERFACE_FONT,
      fontWeight: 400,
      fontSize: column.lineSize,
      lineHeight: LINE_LEADING,
    },
    fitted.lineRows.map((row) => words({ whiteSpace: 'nowrap' }, row)),
  );
  const top = box({ flexDirection: 'column' }, fitted.lineRows.length === 0 ? [title] : [title, line]);
  const { fontSize, side } = fitPageButton(card.button, column);
  const buttonLook = { background: card.look.accent, words: card.look.background };
  return box(
    {
      flexDirection: 'column',
      justifyContent: 'space-between',
      alignItems: 'flex-start',
      width: column.width,
      height: INSIDE_HEIGHT,
      flexShrink: 0,
    },
    [top, actionButton(card.button, buttonLook, fontSize, side)],
  );
}

/**
 * Draws the picture of a page.
 *
 * @param card - what it shows
 * @param brand - the brand, for the cat
 * @returns the picture's tree
 */
export function pageCardTree(card: PageCard, brand: CardBrand): CardNode {
  const { look, piece } = card;
  const parts = piece === null ? [wordsNode(card, wideColumn)] : [pieceNode(piece), wordsNode(card, narrowColumn)];
  return cardFrame(look.background, look.words, parts, bigCatIn(brand, look.accent));
}
