/**
 * How the words above a card's button fit (P07 "How the words fit" and P08 "The longest words",
 * canvas Version 96, Robert, 12 Dec 2026: "a design thinking system" for long usernames and long
 * titles). One engine fits every part of a card in order, so any real words fit the 1200 × 630
 * card:
 *
 * 1. Room: the words column (wordsWidthBeside()). The title and the quote may run over the corner
 *    cat's column; every other line keeps 170 px clear of it.
 * 2. Each part takes its own fit (fit.ts): the title in one, two or three lines, the writer
 *    line ("by @username") on its own line, the quiet line ("Fiction · Classic") on one, the other
 *    lines in one or two, the quote cut to 40 letters.
 * 3. Height: the words above the button get 398 px (518 on a card with no foot). Over that, in
 *    order: the quote and then the title lose a line, the story's line goes to one line, the
 *    quiet line drops unless it must stay, the line under the title drops. The writer line never
 *    drops. No card has a small label above its title (Robert, 1 Jan 2027).
 *
 * Who calls it: drawings.ts, more-drawings.ts and website-drawings.ts. What it calls: the fits in
 * fit.ts and the drawn pieces in card-parts.ts.
 */
import { CAT_CLEARANCE, measuredBlock, READING_FONT } from './card-parts.ts';
import type { CardNode } from './cards.ts';
import {
  type CardFont,
  clampLines,
  wrapWords,
  fitOtherLine,
  fitPageTitle,
  fitQuietLine,
  fitQuote,
  fitsOneLine,
  fitTitle,
  fitTitleInLines,
  fitWriter,
  type FittedLines,
  type TitleStart,
} from './fit.ts';

/** One part of the words above a card's button, named after the board's classes. */
export type TopPart =
  /** .lp-t: the big title in Literata; a page's title (keepsEveryWord) gets smaller before it is cut. */
  | { kind: 'title'; text: string; colour: string; start?: TitleStart; keepsEveryWord?: boolean }
  /** .lp-t.m: the home page's headline, one sentence a line. */
  | { kind: 'headline'; lines: string[]; colour: string; start?: TitleStart }
  /** .lp-m "by …": the writer line; name is the pen name or @username alone. */
  | { kind: 'writer'; text: string; name: string }
  /**
   * The quiet line under the writer: the genre and the state, a chapter's place or a thread's space.
   * mustStay: words that are never lost, such as "For mature readers" and "Historical text".
   */
  | { kind: 'quiet'; text: string; mustStay?: boolean }
  /** .lp-m: a short line in Inter 600, such as the story's name on a chapter's card. */
  | { kind: 'meta'; text: string }
  /** .lp-l: a blurb or a writer's line in Inter 400. */
  | { kind: 'line'; text: string; colour: string }
  /** .lp-q: a quote in Literata, cut to 40 letters. */
  | { kind: 'quote'; text: string; colour: string }
  /**
   * .lp-src: where a quote comes from. Since Version 98 a classic gives two: the work's title,
   * then "by Author" on its own line, which is never cut (whole) and sits 8 px closer to the line
   * above it (board .lp-src + .lp-src { margin-top: -8px }).
   */
  | { kind: 'source'; text: string; whole?: boolean };

/** The room the words above the button get (Version 96, rule 7): 518 less the button and its gap. */
const HEIGHT_WITH_FOOT = 398;
const HEIGHT_WITHOUT_FOOT = 518;
/** The gap between parts (board .lp-top gap). */
const PART_GAP = 16;
/** A quote keeps 120 px clear on its right (board .lp-q margin-right). */
const QUOTE_RIGHT_ROOM = 120;
/** The source line: 34/42 on one line, else 30/38 in two (board .lp-src). */
const SOURCE_SIZE = 34;
const SOURCE_LINE = 42;
const SOURCE_SMALL_SIZE = 30;
const SOURCE_SMALL_LINE = 38;
/** A second source line sits this much closer to the first (board .lp-src + .lp-src). */
const SOURCE_PAIR_PULL = 8;
/** The most tries the height step makes before it keeps what it has. */
const MOST_TRIES = 8;

/** What the height step has taken away so far. */
interface GiveWay {
  titleLines: number;
  quoteLines: number;
  otherLines: number;
  dropLine: boolean;
  dropQuiet: boolean;
}

/** One fitted part: its drawing and how tall it is. */
interface FittedPart {
  node: CardNode;
  height: number;
}

/**
 * Fitted lines drawn in Literata 600 (a title or a quote), which may run over the cat's column.
 *
 * @param fitted - the size and lines
 * @param colour - the words' colour
 * @returns the drawing and its height
 */
function literataPart(fitted: FittedLines, colour: string): FittedPart {
  const style = {
    fontFamily: READING_FONT,
    fontWeight: 600,
    fontSize: fitted.fontSize,
    lineHeight: `${fitted.lineHeight}px`,
    letterSpacing: -0.02 * fitted.fontSize,
    color: colour,
  };
  return { node: measuredBlock(fitted.lines, style, true), height: fitted.lines.length * fitted.lineHeight };
}

/**
 * Fitted lines drawn in Inter (the writer line, the story's line, a blurb).
 *
 * @param fitted - the size and lines
 * @param weight - 600 (.lp-m) or 400 (.lp-l)
 * @param colour - the words' colour, or undefined for the card's own
 * @returns the drawing and its height
 */
function interPart(fitted: FittedLines, weight: 400 | 600, colour?: string): FittedPart {
  const style: Record<string, string | number> = {
    fontWeight: weight,
    fontSize: fitted.fontSize,
    lineHeight: `${fitted.lineHeight}px`,
  };
  if (colour !== undefined) style.color = colour;
  return { node: measuredBlock(fitted.lines, style), height: fitted.lines.length * fitted.lineHeight };
}

/**
 * A source line under a quote: one line at 34 px when it fits, else two lines at 30 px. A whole
 * line (a classic's "by Author", Version 98) wraps at 30 px as far as it needs and is never cut.
 *
 * @param text - the words
 * @param width - the room clear of the cat
 * @param whole - true when the line may never be cut
 * @returns the drawing and its height
 */
function sourcePart(text: string, width: number, whole: boolean): FittedPart {
  const font: CardFont = 'inter-600';
  const oneLine = fitsOneLine(text, { font, fontSize: SOURCE_SIZE }, width);
  const fontSize = oneLine ? SOURCE_SIZE : SOURCE_SMALL_SIZE;
  const lineHeight = oneLine ? SOURCE_LINE : SOURCE_SMALL_LINE;
  // Step 1: the lines; a whole line keeps every word, any other line is cut after two.
  let lines = [text];
  if (!oneLine) {
    lines = whole ? wrapWords(text, { font, fontSize }, width) : clampLines(text, { font, fontSize }, width, 2);
  }
  const style = { fontWeight: 600, fontSize, lineHeight: `${lineHeight}px` };
  return { node: measuredBlock(lines, style), height: lines.length * lineHeight };
}

/**
 * Pulls each source line that follows another 8 px up (board .lp-src + .lp-src), so a classic's
 * title and "by Author" read as one block.
 *
 * @param parts - the card's parts, top to bottom
 * @param fitted - each part's fit, in the same order (null where the height step dropped it)
 * @returns the fitted parts with the pull applied, dropped parts left out
 */
function pullSourcePairs(parts: TopPart[], fitted: (FittedPart | null)[]): FittedPart[] {
  const kept: FittedPart[] = [];
  fitted.forEach((part, index) => {
    if (part === null) return;
    // Step 1: only a source line right under a source line that is drawn moves up.
    const follows = parts[index]?.kind === 'source' && parts[index - 1]?.kind === 'source';
    if (!follows || (fitted[index - 1] ?? null) === null) {
      kept.push(part);
      return;
    }
    // Step 2: move it up 8 px and count it 8 px shorter, so the height step sees the real height.
    const node = { ...part.node, props: { ...part.node.props, style: { ...part.node.props.style, marginTop: -SOURCE_PAIR_PULL } } };
    kept.push({ node, height: part.height - SOURCE_PAIR_PULL });
  });
  return kept;
}

/** How one kind of part is fitted: the part, the room clear of the cat and what was taken away. */
type PartFitter<Kind extends TopPart['kind']> = (
  part: Extract<TopPart, { kind: Kind }>,
  width: number,
  giveWay: GiveWay,
) => FittedPart | null;

/**
 * The fit of each kind of part, or null when the height step dropped it. A title and a quote may
 * run over the cat's column, so their room is the column plus the 170 px the others keep clear.
 */
const partFitters: { [Kind in TopPart['kind']]: PartFitter<Kind> } = {
  title: (part, width, giveWay) =>
    literataPart(
      (part.keepsEveryWord === true ? fitPageTitle : fitTitle)(
        part.text, width + CAT_CLEARANCE, part.start, giveWay.titleLines),
      part.colour,
    ),
  headline: (part, width) => literataPart(fitTitleInLines(part.lines, width + CAT_CLEARANCE, part.start), part.colour),
  writer: (part, width) => interPart(fitWriter(part.text, part.name, width), 600),
  quiet: (part, width, giveWay) =>
    giveWay.dropQuiet && part.mustStay !== true ? null : interPart(fitQuietLine(part.text, width), 400),
  meta: (part, width, giveWay) => interPart(fitOtherLine(part.text, 'inter-600', width, giveWay.otherLines), 600),
  line: (part, width, giveWay) =>
    giveWay.dropLine
      ? null
      : interPart(fitOtherLine(part.text, 'inter-400', width, giveWay.otherLines), 400, part.colour),
  quote: (part, width, giveWay) =>
    literataPart(fitQuote(part.text, width + CAT_CLEARANCE - QUOTE_RIGHT_ROOM, giveWay.quoteLines), part.colour),
  source: (part, width) => sourcePart(part.text.trim(), width, part.whole === true),
};

/**
 * One part fitted to the room the height step leaves it, or null when that step dropped it.
 *
 * @param part - the part
 * @param width - the words column's width, clear of the cat
 * @param giveWay - what the height step has taken away
 * @returns the fitted part, or null
 */
function fitPart(part: TopPart, width: number, giveWay: GiveWay): FittedPart | null {
  const fitter = partFitters[part.kind] as PartFitter<TopPart['kind']>;
  return fitter(part as never, width, giveWay);
}

/**
 * The height step's order (Version 96, rule 7): each step says whether it applies to the card's
 * parts as they stand, and what it takes away.
 */
interface GiveWayStep {
  applies: (giveWay: GiveWay, has: (kind: TopPart['kind']) => boolean) => boolean;
  take: (giveWay: GiveWay) => GiveWay;
}
const giveWaySteps: GiveWayStep[] = [
  // 1. The quote, then the title, loses a line (down to two).
  {
    applies: (giveWay, has) => giveWay.quoteLines > 2 && has('quote'),
    take: (giveWay) => ({ ...giveWay, quoteLines: giveWay.quoteLines - 1 }),
  },
  {
    applies: (giveWay, has) => giveWay.titleLines > 2 && has('title'),
    take: (giveWay) => ({ ...giveWay, titleLines: giveWay.titleLines - 1 }),
  },
  // 2. The story's line (and any other line) goes to one line.
  {
    applies: (giveWay, has) => giveWay.otherLines > 1 && (has('meta') || has('line')),
    take: (giveWay) => ({ ...giveWay, otherLines: 1 }),
  },
  // 3. The quiet line drops, except words that must stay.
  {
    applies: (giveWay, has) => !giveWay.dropQuiet && has('quiet'),
    take: (giveWay) => ({ ...giveWay, dropQuiet: true }),
  },
  // 4. The line under the title drops.
  {
    applies: (giveWay, has) => !giveWay.dropLine && has('line'),
    take: (giveWay) => ({ ...giveWay, dropLine: true }),
  },
  // 5. Last of all, the title keeps one line.
  {
    applies: (giveWay, has) => giveWay.titleLines > 1 && has('title'),
    take: (giveWay) => ({ ...giveWay, titleLines: 1 }),
  },
];

/**
 * The next thing the height step takes away (Version 96, rule 7), or null when nothing is left.
 *
 * @param giveWay - what it has taken so far
 * @param parts - the card's parts
 * @returns what it takes next
 */
function nextGiveWay(giveWay: GiveWay, parts: TopPart[]): GiveWay | null {
  const has = (kind: TopPart['kind']) => parts.some((part) => part.kind === kind);
  const step = giveWaySteps.find((candidate) => candidate.applies(giveWay, has));
  return step === undefined ? null : step.take(giveWay);
}

/**
 * The words above a card's button, fitted part by part and then to the card's height.
 *
 * @param parts - the parts, top to bottom
 * @param width - the words column's width, clear of the cat (wordsWidthBeside())
 * @param hasFoot - true when the card has a button or facts under the words
 * @returns the drawn parts, for wordsColumn()
 */
export function fittedTop(parts: TopPart[], width: number, hasFoot: boolean): CardNode[] {
  const budget = hasFoot ? HEIGHT_WITH_FOOT : HEIGHT_WITHOUT_FOOT;
  let giveWay: GiveWay = { titleLines: 3, quoteLines: 3, otherLines: 2, dropLine: false, dropQuiet: false };
  let fitted: FittedPart[] = [];
  for (let attempt = 0; attempt < MOST_TRIES; attempt += 1) {
    // Step 1: fit every part to what the height step leaves it.
    fitted = pullSourcePairs(
      parts,
      parts.map((part) => fitPart(part, width, giveWay)),
    );
    // Step 2: done when the parts and the gaps between them fit the height.
    const height = fitted.reduce((sum, part) => sum + part.height, 0) + PART_GAP * Math.max(0, fitted.length - 1);
    if (height <= budget) break;
    // Step 3: else take away the next thing, in the board's order.
    const next = nextGiveWay(giveWay, parts);
    if (next === null) break;
    giveWay = next;
  }
  return fitted.map((part) => part.node);
}
