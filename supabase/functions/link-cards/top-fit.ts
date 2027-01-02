/**
 * How the words above a card's button fit (P07 "How the words fit" and P08 "The longest words",
 * canvas Version 96, Robert, 12 Dec 2026: "a design thinking system" for long usernames and long
 * titles). One engine fits every part of a card in order, so any real words fit the 1200 × 630
 * card:
 *
 * 1. Room: the words column (wordsWidthBeside()). The title may run over the corner cat's
 *    column; every other line keeps 170 px clear of it.
 * 2. Each part takes its own fit (fit.ts): the title in one, two or three lines, the writer
 *    line ("by @username") on its own line, the quiet line ("Fiction · Classic") on one, the other
 *    lines in one or two.
 * 3. Height: the words above the button get 398 px (518 on a card with no foot). Over that, in
 *    order: the title loses a line, the story's line goes to one line, the
 *    quiet line drops unless it must stay, the line under the title drops. The writer line never
 *    drops. No card has a small label above its title (Robert, 1 Jan 2027).
 *
 * Who calls it: drawings.ts, more-drawings.ts and website-drawings.ts. What it calls: the fits in
 * fit.ts and the drawn pieces in card-parts.ts.
 */
import { CAT_CLEARANCE, measuredBlock, READING_FONT } from './card-parts.ts';
import type { CardNode } from './cards.ts';
import {
  fitOtherLine,
  fitPageTitle,
  fitQuietLine,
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
  | { kind: 'line'; text: string; colour: string };

/** The room the words above the button get (Version 96, rule 7): 518 less the button and its gap. */
const HEIGHT_WITH_FOOT = 398;
const HEIGHT_WITHOUT_FOOT = 518;
/** The gap between parts (board .lp-top gap). */
const PART_GAP = 16;
/** The most tries the height step makes before it keeps what it has. */
const MOST_TRIES = 8;

/** What the height step has taken away so far. */
interface GiveWay {
  titleLines: number;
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
 * Fitted lines drawn in Literata 600 (a title), which may run over the cat's column.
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

/** How one kind of part is fitted: the part, the room clear of the cat and what was taken away. */
type PartFitter<Kind extends TopPart['kind']> = (
  part: Extract<TopPart, { kind: Kind }>,
  width: number,
  giveWay: GiveWay,
) => FittedPart | null;

/**
 * The fit of each kind of part, or null when the height step dropped it. A title may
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
  // 1. The title loses a line (down to two).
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
  let giveWay: GiveWay = { titleLines: 3, otherLines: 2, dropLine: false, dropQuiet: false };
  let fitted: FittedPart[] = [];
  for (let attempt = 0; attempt < MOST_TRIES; attempt += 1) {
    // Step 1: fit every part to what the height step leaves it.
    fitted = parts.map((part) => fitPart(part, width, giveWay)).filter((part) => part !== null);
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
