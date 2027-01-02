/**
 * The piece of a page beside the words of its link picture (S1-E18-65; Sasha's math, 2 January 2027,
 * section 5): the first two headings of a guide, a prompt, two books, the first lines of a play and so on.
 * A piece is 400 px wide and 518 px tall. Its words are the page's own, never a member's.
 *
 * Who calls it: page-card.ts. What it calls: the letter widths in fit.ts, so no word is cut by surprise.
 */
import { READING_FONT, RASPBERRY, INTERFACE_FONT } from './card-parts.ts';
import { box, cardColours, words, type CardNode } from './cards.ts';
import { LINE_MAY_END, textWidth, wrapWords, type CardFont, type TextStyle } from './fit.ts';
import { heroColours } from './page-look.ts';
import { INSIDE_HEIGHT, PIECE_WIDTH } from './page-fit.ts';
import { sentencesOf } from '../../../src/lib/sentences.ts';
import { linkPreviewPalette as palette } from '../../../server/link-preview-palette.ts';

/** A book of the "covers" piece. */
export interface PieceCover {
  title: string;
  /** The cover's color as #RRGGBB, or null for the plain cover. */
  colour: string | null;
}

/** What may stand beside the words. */
export type PagePiece =
  /** The first two headings of a guide. */
  | { kind: 'guide'; headings: string[] }
  /** Five first names like a wheel; the one in the middle has its meaning. */
  | { kind: 'names'; names: string[]; meaning: string }
  | { kind: 'prompt'; name: string; text: string }
  /** The choice who can read a story; the first one is taken. */
  | { kind: 'readers'; title: string; choices: string[] }
  | { kind: 'talk'; lines: string[] }
  /** A page of a story, with a bookmark or a cursor. */
  | { kind: 'page'; title: string; text: string; mark: 'bookmark' | 'cursor' | null }
  /** The first lines of a play; a line without a speaker is a direction. */
  | { kind: 'play'; lines: { speaker: string; text: string }[] }
  | { kind: 'recipe'; name: string; rows: { amount: string; what: string }[] }
  | { kind: 'class'; task: string; due: string; students: { name: string; state: string }[] }
  /** Three people of a story, each tied to the next. */
  | { kind: 'people'; names: string[] }
  | { kind: 'club'; name: string; text: string }
  | { kind: 'covers'; covers: PieceCover[] };

/** The paper, the pale mark and the quiet words of the pieces, from the drawing. */
const PAPER = '#FFFBF2';
const PALE_MARK = '#FBD3DE';
const QUIET_NAME = '#6F5A78';
const QUIET_WORDS = '#5F5266';
const PALE_VIOLET = '#E4D3FB';
const PAPER_LINE = '#E4DCD3';
const DUE_RED = '#A00340';
const PADDING = 36;
const INSIDE_WIDTH = PIECE_WIDTH - 2 * PADDING;
/** The smallest words of a piece, so they can be read in a chat. */
const SMALLEST_WORDS = 25;

/** How a paragraph of a piece is set. */
interface ParagraphStyle extends TextStyle {
  lineHeight: number;
  colour?: string;
}

/** The CSS of each card font. */
const fontStyles: Record<CardFont, Record<string, string | number>> = {
  'inter-400': { fontFamily: INTERFACE_FONT, fontWeight: 400 },
  'inter-600': { fontFamily: INTERFACE_FONT, fontWeight: 600 },
  'literata-600': { fontFamily: READING_FONT, fontWeight: 600 },
  'literata-600-italic': { fontFamily: READING_FONT, fontWeight: 600, fontStyle: 'italic' },
};

/**
 * A style made smaller until the widest word fits the room, so a long word is never cut.
 *
 * @param text - the words
 * @param style - the style
 * @param room - the width
 * @returns the style, smaller when it has to be
 */
function fittingWords<Style extends TextStyle>(text: string, style: Style, room: number): Style {
  const widest = Math.max(
    ...text.split(LINE_MAY_END).map((word) => textWidth(word, style.font, style.fontSize, style.letterSpacing ?? 0)),
  );
  if (widest <= room) return style;
  return { ...style, fontSize: Math.max(Math.floor((style.fontSize * room) / widest), 20) };
}

/**
 * Words set in rows that were measured, so the drawing library breaks nothing by itself.
 *
 * @param text - the words
 * @param wanted - their style
 * @param room - the width
 * @param extra - more CSS for the block
 * @returns the block and its height
 */
function paragraph(
  text: string,
  wanted: ParagraphStyle,
  room: number,
  extra: Record<string, string | number> = {},
): { node: CardNode; height: number } {
  const style = fittingWords(text, wanted, room);
  const rows = wrapWords(text, style, room);
  const node = box(
    {
      flexDirection: 'column',
      ...fontStyles[style.font],
      fontSize: style.fontSize,
      lineHeight: style.lineHeight,
      letterSpacing: style.letterSpacing ?? 0,
      color: style.colour ?? cardColours.ink,
      ...extra,
    },
    rows.map((row) => words({ whiteSpace: 'nowrap' }, row)),
  );
  return { node, height: rows.length * style.fontSize * style.lineHeight };
}

/**
 * The paper a piece stands on.
 *
 * @param children - what stands on it
 * @param extra - more CSS
 * @returns the sheet
 */
function sheet(children: CardNode[], extra: Record<string, string | number> = {}): CardNode {
  return box(
    {
      position: 'relative',
      overflow: 'hidden',
      flexDirection: 'column',
      flexShrink: 0,
      width: PIECE_WIDTH,
      height: INSIDE_HEIGHT,
      padding: PADDING,
      borderRadius: 24,
      background: PAPER,
      color: cardColours.ink,
      ...extra,
    },
    children,
  );
}

/**
 * As many whole sentences as fit a height.
 *
 * @param text - the text
 * @param style - its style
 * @param room - the width
 * @param height - the height
 * @returns the sentences; none when even the first one is too long
 */
function wholeSentences(text: string, style: ParagraphStyle, room: number, height: number): string {
  let kept = '';
  for (const { text: sentence } of sentencesOf(text)) {
    const longer = kept === '' ? sentence : `${kept} ${sentence}`;
    const rows = wrapWords(longer, style, room).length;
    if (rows * style.fontSize * style.lineHeight > height) break;
    kept = longer;
  }
  return kept;
}

/**
 * The biggest of some sizes at which texts fit a height together.
 *
 * @param texts - the texts, each a paragraph of its own
 * @param style - their style; its size is the biggest
 * @param sizes - the smaller sizes, the biggest first
 * @param room - the width and height
 * @returns the style at that size, or at the last one when none fits
 */
function fittingHeight(
  texts: string[],
  style: ParagraphStyle,
  sizes: readonly number[],
  room: { width: number; height: number },
): ParagraphStyle {
  const heightAt = (wanted: ParagraphStyle) =>
    texts.reduce((total, text) => total + paragraph(text, wanted, room.width).height, 0);
  const styles = [style, ...sizes.map((fontSize) => ({ ...style, fontSize }))];
  return styles.find((wanted) => heightAt(wanted) <= room.height) ?? styles.at(-1) ?? style;
}

/** The first two headings of a guide, each under its number: smaller when they are long, never cut. */
function guidePiece(headings: string[]): CardNode {
  const [side, circle, gapUnderCircle, gapBetween] = [32, 72, 16, 34];
  const shown = headings.slice(0, 2);
  const width = PIECE_WIDTH - 2 * side;
  const inside = INSIDE_HEIGHT - 2 * side;
  // What the numbers and the gaps leave for the words.
  const height = inside - shown.length * (circle + gapUnderCircle) - (shown.length - 1) * gapBetween;
  const biggest: ParagraphStyle = { font: 'literata-600', fontSize: 42, lineHeight: 1.18 };
  const style = fittingHeight(shown, biggest, [38, 34, 30], { width, height });
  const steps = shown.map((heading, index) => {
    const look = { size: circle, fontSize: 38, background: cardColours.ink, colour: cardColours.white };
    const text = paragraph(heading, style, width);
    const node = box({ flexDirection: 'column', gap: gapUnderCircle }, [initialsCircle(String(index + 1), look), text.node]);
    return { node, height: circle + gapUnderCircle + text.height };
  });
  // Two very long headings: the first one alone.
  return sheet(wholeParts(steps, gapBetween, inside), { padding: side, gap: gapBetween });
}

/**
 * A circle with a number or a name's first letters.
 *
 * @param letters - what stands in it
 * @param look - its size, the letters' size and the two colors
 * @returns the circle
 */
function initialsCircle(
  letters: string,
  look: { size: number; fontSize: number; background: string; colour: string },
): CardNode {
  return box(
    {
      width: look.size,
      height: look.size,
      flexShrink: 0,
      alignItems: 'center',
      justifyContent: 'center',
      borderRadius: look.size / 2,
      background: look.background,
      color: look.colour,
      ...fontStyles['inter-600'],
      fontSize: look.fontSize,
      lineHeight: 1,
    },
    letters,
  );
}

/** Five names like a wheel that turns: the outer two are cut by the sheet's edge on purpose. */
function namesPiece(names: string[], meaning: string): CardNode {
  const tops = [-20, 72, 164, 379, 471];
  const rows = names.slice(0, 5).map((name, index) => {
    const isMiddle = index === 2;
    const look: ParagraphStyle = isMiddle
      ? { font: 'literata-600', fontSize: 84, lineHeight: 1.05, colour: cardColours.white }
      : { font: 'literata-600', fontSize: 60, lineHeight: 1, colour: QUIET_NAME };
    const line = paragraph(name, look, INSIDE_WIDTH).node;
    if (!isMiddle) return box({ position: 'absolute', left: PADDING, top: tops[index] ?? 0 }, [line]);
    const meaningStyle: ParagraphStyle = { font: 'inter-400', fontSize: 32, lineHeight: 1.4, colour: cardColours.white };
    return box(
      {
        position: 'absolute',
        left: 0,
        top: tops[index] ?? 0,
        width: PIECE_WIDTH,
        height: 183,
        flexDirection: 'column',
        justifyContent: 'center',
        gap: 4,
        padding: `0 ${PADDING}px`,
        background: cardColours.ink,
      },
      [line, paragraph(meaning, meaningStyle, INSIDE_WIDTH).node],
    );
  });
  return sheet(rows);
}

/** A prompt under a large quotation mark: its name, then as many whole sentences as fit. */
function promptPiece(name: string, text: string): CardNode {
  const title = paragraph(name, { font: 'literata-600', fontSize: 44, lineHeight: 1.15 }, INSIDE_WIDTH);
  const style: ParagraphStyle = { font: 'inter-400', fontSize: 28, lineHeight: 1.4, colour: cardColours.body };
  const room = INSIDE_HEIGHT - 170 - PADDING - title.height - 14;
  // A long first sentence takes the smallest words before it is left out.
  const smaller = { ...style, fontSize: SMALLEST_WORDS };
  const kept = wholeSentences(text, style, INSIDE_WIDTH, room);
  const small = kept === '' ? wholeSentences(text, smaller, INSIDE_WIDTH, room) : '';
  const mark = words(
    { position: 'absolute', left: 24, top: 10, ...fontStyles['literata-600'], fontSize: 300, lineHeight: 1, color: PALE_MARK },
    '\u201C',
  );
  const parts = [mark, title.node];
  if (kept !== '') parts.push(paragraph(kept, style, INSIDE_WIDTH).node);
  else if (small !== '') parts.push(paragraph(small, smaller, INSIDE_WIDTH).node);
  return sheet(parts, { justifyContent: 'flex-end', gap: 14 });
}

/** A tick, drawn, because the card fonts don't hold the sign. */
function tick(): CardNode {
  const svg =
    `<svg xmlns="http://www.w3.org/2000/svg" width="30" height="30" viewBox="0 0 24 24" fill="none" ` +
    `stroke="${cardColours.white}" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12.5l4.5 4.5L19 7.5"/></svg>`;
  return { type: 'img', props: { src: `data:image/svg+xml;base64,${btoa(svg)}`, width: 30, height: 30 } };
}

/** The choice who can read a story, as on the page: the first one is taken. */
function readersPiece(title: string, choices: string[]): CardNode {
  const room = PIECE_WIDTH - 2 * 32;
  const heading = paragraph(title, { font: 'literata-600', fontSize: 38, lineHeight: 1.15, letterSpacing: -0.7 }, room).node;
  const rows = choices.slice(0, 3).map((choice, index) => {
    const isTaken = index === 0;
    const look = { font: 'inter-600', fontSize: 34, lineHeight: 1, colour: isTaken ? cardColours.white : cardColours.ink } as const;
    return box(
      {
        height: 84,
        alignItems: 'center',
        gap: 12,
        padding: '0 28px',
        borderRadius: 16,
        border: `3px solid ${isTaken ? cardColours.ink : QUIET_NAME}`,
        background: isTaken ? cardColours.ink : cardColours.white,
      },
      [...(isTaken ? [tick()] : []), paragraph(choice, look, room - 62 - (isTaken ? 42 : 0)).node],
    );
  });
  return sheet([box({ marginBottom: 8 }, [heading]), ...rows], { padding: `${PADDING}px 32px`, gap: 20, justifyContent: 'center' });
}

/** Three bubbles of talk, with the page's own words. */
function talkPiece(lines: string[]): CardNode {
  const looks = [
    { background: heroColours.sky, colour: cardColours.ink },
    { background: heroColours.yellow, colour: cardColours.ink },
    { background: cardColours.ink, colour: cardColours.white },
  ];
  const bubbles = lines.slice(0, 3).map((line, index) => {
    const look = looks[index] ?? { background: cardColours.ink, colour: cardColours.white };
    const style: ParagraphStyle = { font: 'inter-600', fontSize: 34, lineHeight: 1.25, colour: look.colour };
    return box(
      {
        padding: '26px 30px',
        borderRadius: 24,
        background: look.background,
        alignSelf: index === 1 ? 'flex-end' : 'flex-start',
      },
      [paragraph(line, style, PIECE_WIDTH - 60).node],
    );
  });
  return box(
    { flexDirection: 'column', flexShrink: 0, width: PIECE_WIDTH, height: INSIDE_HEIGHT, justifyContent: 'center', gap: 24 },
    bubbles,
  );
}

/** A raspberry ribbon that hangs over the top of a page. */
function bookmark(): CardNode {
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="34" height="60"><path d="M0 0H34V60L17 46.8L0 60Z" fill="${RASPBERRY}"/></svg>`;
  return {
    type: 'img',
    props: { src: `data:image/svg+xml;base64,${btoa(svg)}`, width: 34, height: 60, style: { position: 'absolute', right: PADDING, top: 0 } },
  };
}

/** A page of a story: its title and the first lines. */
function storyPagePiece(piece: Extract<PagePiece, { kind: 'page' }>): CardNode {
  const hasBookmark = piece.mark === 'bookmark';
  // The title keeps clear of the bookmark.
  const titleRoom = hasBookmark ? INSIDE_WIDTH - 46 : INSIDE_WIDTH;
  const title = paragraph(piece.title, { font: 'literata-600', fontSize: 46, lineHeight: 1.15 }, titleRoom);
  const biggest: ParagraphStyle = { font: 'literata-600', fontSize: 38, lineHeight: 1.45 };
  const room = { width: INSIDE_WIDTH, height: INSIDE_HEIGHT - 2 * PADDING - 8 - title.height - 22 };
  const style = fittingHeight([piece.text], biggest, [34, 30, 26], room);
  const fitted = fittingWords(piece.text, style, INSIDE_WIDTH);
  const rows = wrapWords(piece.text, fitted, INSIDE_WIDTH);
  const lineNodes = rows.map((row, index) => {
    const isLast = index === rows.length - 1;
    const cursor = box({ width: 4, height: 40, marginLeft: 6, background: RASPBERRY });
    const line = words({ whiteSpace: 'nowrap' }, row);
    return box({ alignItems: 'center' }, isLast && piece.mark === 'cursor' ? [line, cursor] : [line]);
  });
  const text = box(
    { flexDirection: 'column', ...fontStyles['literata-600'], fontSize: fitted.fontSize, lineHeight: fitted.lineHeight },
    lineNodes,
  );
  return sheet([...(hasBookmark ? [bookmark()] : []), box({ marginTop: 8 }, [title.node]), text], { gap: 22 });
}

/** The first lines of a play, as the editor sets them. */
function playPiece(lines: { speaker: string; text: string }[]): CardNode {
  const parts = lines.map(({ speaker, text }) => {
    if (speaker === '') {
      const style = { font: 'literata-600-italic', fontSize: 30, lineHeight: 1.3, letterSpacing: 0.9, colour: QUIET_WORDS } as const;
      return paragraph(text, style, INSIDE_WIDTH);
    }
    const name = paragraph(
      speaker.toLocaleUpperCase(),
      { font: 'inter-600', fontSize: SMALLEST_WORDS, lineHeight: 1.3, letterSpacing: 1.5, colour: RASPBERRY },
      INSIDE_WIDTH,
    );
    const said = paragraph(text, { font: 'literata-600', fontSize: 38, lineHeight: 1.2 }, INSIDE_WIDTH);
    return { node: box({ flexDirection: 'column' }, [name.node, said.node]), height: name.height + said.height };
  });
  return sheet(wholeParts(parts, 26, INSIDE_HEIGHT - 2 * PADDING), { gap: 26, justifyContent: 'center' });
}

/**
 * The parts of a list that fit a height, from the first one on.
 *
 * @param parts - the parts with their heights
 * @param gap - the room between two of them
 * @param room - the height
 * @returns the ones that fit
 */
function wholeParts(parts: { node: CardNode; height: number }[], gap: number, room: number): CardNode[] {
  let used = -gap;
  const kept: CardNode[] = [];
  for (const part of parts) {
    used += gap + part.height;
    if (used > room) break;
    kept.push(part.node);
  }
  return kept;
}

/** A recipe: its name and the first things it needs. */
function recipePiece(name: string, rows: { amount: string; what: string }[]): CardNode {
  const title = paragraph(name, { font: 'literata-600', fontSize: 44, lineHeight: 1.15 }, INSIDE_WIDTH);
  const look = { fontSize: 30, lineHeight: 1.25 };
  // The amounts stand in one column, as wide as the widest of them.
  const widest = Math.max(0, ...rows.map(({ amount }) => textWidth(amount, 'inter-600', look.fontSize)));
  const amountWidth = Math.min(Math.max(widest, 104), 170);
  const parts = rows.map(({ amount, what }) => {
    const left = paragraph(amount, { font: 'inter-600', ...look }, amountWidth);
    const right = paragraph(what, { font: 'inter-400', ...look }, INSIDE_WIDTH - amountWidth - 18);
    const node = box({ gap: 18, padding: '15px 0', borderTop: `2px solid ${PAPER_LINE}` }, [
      box({ width: amountWidth, flexShrink: 0 }, [left.node]),
      right.node,
    ]);
    return { node, height: Math.max(left.height, right.height) + 32 };
  });
  const room = INSIDE_HEIGHT - 2 * PADDING - title.height - 14;
  return sheet([box({ marginBottom: 14 }, [title.node]), ...wholeParts(parts, 0, room)]);
}

/**
 * The first letters of a name's first two words.
 *
 * @param name - the name
 * @returns "MR" for "Mara Rus"; signs such as "&" don't count
 */
function initialsOf(name: string): string {
  const parts = name.split(/\s+/u).filter((part) => /^\p{L}/u.test(part));
  return parts.slice(0, 2).map((part) => [...part][0]?.toLocaleUpperCase() ?? '').join('');
}

/** A class: the task, the day it is due and the invented students of the page. */
function classPiece(piece: Extract<PagePiece, { kind: 'class' }>): CardNode {
  const room = PIECE_WIDTH - 2 * 32;
  const task = paragraph(piece.task, { font: 'literata-600', fontSize: 42, lineHeight: 1.15 }, room);
  const due = paragraph(piece.due, { font: 'inter-600', fontSize: 28, lineHeight: 1.4, colour: DUE_RED }, room);
  const head = box(
    { flexDirection: 'column', gap: 12, width: PIECE_WIDTH, padding: '36px 32px 30px', background: PALE_VIOLET },
    [task.node, due.node],
  );
  const circles = [palette.yellow, palette.sky];
  const parts = piece.students.slice(0, 2).map(({ name, state }, index) => {
    const who = paragraph(name, { font: 'inter-600', fontSize: 32, lineHeight: 1.1 }, room - 88);
    const how = paragraph(state, { font: 'inter-400', fontSize: SMALLEST_WORDS, lineHeight: 1.3, colour: QUIET_WORDS }, room - 88);
    const circle = initialsCircle(initialsOf(name), {
      size: 68,
      fontSize: 26,
      background: circles[index] ?? palette.sky,
      colour: cardColours.ink,
    });
    const node = box({ alignItems: 'center', gap: 20, padding: '22px 32px 0' }, [
      circle,
      box({ flexDirection: 'column', gap: 4 }, [who.node, how.node]),
    ]);
    return { node, height: Math.max(68, who.height + 4 + how.height) + 22 };
  });
  const headHeight = 36 + task.height + 12 + due.height + 30;
  return sheet([head, ...wholeParts(parts, 0, INSIDE_HEIGHT - headHeight - 16)], { padding: 0 });
}

/** Three people of a story, each tied to the next by a raspberry line. */
function peoplePiece(names: string[]): CardNode {
  const places = [
    { x: 120, y: 120, background: PALE_VIOLET },
    { x: 270, y: 265, background: palette.pink },
    { x: 120, y: 410, background: palette.sky },
  ];
  const svg =
    `<svg xmlns="http://www.w3.org/2000/svg" width="${PIECE_WIDTH}" height="${INSIDE_HEIGHT}">` +
    `<path d="M120 120L270 265L120 410" stroke="${RASPBERRY}" stroke-width="5" fill="none"/></svg>`;
  const lines: CardNode = {
    type: 'img',
    props: {
      src: `data:image/svg+xml;base64,${btoa(svg)}`,
      width: PIECE_WIDTH,
      height: INSIDE_HEIGHT,
      style: { position: 'absolute', left: 0, top: 0 },
    },
  };
  const people = names.slice(0, 3).map((name, index) => {
    const place = places[index] ?? { x: 120, y: 120, background: PALE_VIOLET };
    const label = paragraph(name, { font: 'inter-600', fontSize: 30, lineHeight: 1.2 }, 240, { alignItems: 'center' });
    return box(
      {
        position: 'absolute',
        left: place.x - 120,
        top: place.y - 62,
        width: 240,
        flexDirection: 'column',
        alignItems: 'center',
        gap: 6,
      },
      [
        initialsCircle(initialsOf(name), { size: 108, fontSize: 40, background: place.background, colour: cardColours.ink }),
        box({ background: PAPER, padding: '0 6px' }, [label.node]),
      ],
    );
  });
  return sheet([lines, ...people], { padding: 0 });
}

/** A reading club: its banner, its name and what it does. */
function clubPiece(name: string, text: string): CardNode {
  const room = PIECE_WIDTH - 2 * 32;
  // The biggest pair of sizes at which the whole text stands under the name, else the smallest pair.
  const sizes = [[48, 30], [48, 27], [42, 27], [38, SMALLEST_WORDS]] as const;
  const fitted = sizes.map(([nameSize, textSize]) => {
    const title = paragraph(name, { font: 'literata-600', fontSize: nameSize, lineHeight: 1.15 }, room);
    const style: ParagraphStyle = { font: 'inter-400', fontSize: textSize, lineHeight: 1.4, colour: cardColours.body };
    const height = INSIDE_HEIGHT - 170 - 30 - title.height - 14 - 24;
    return { title, style, kept: wholeSentences(text, style, room, height), isWhole: paragraph(text, style, room).height <= height };
  });
  const best = fitted.find(({ isWhole }) => isWhole) ?? fitted.at(-1);
  if (best === undefined) return sheet([]);
  const { title, style, kept } = best;
  const parts = [box({ height: 170, width: PIECE_WIDTH, flexShrink: 0, background: '#D9C8FA' }), box({ margin: '30px 32px 0' }, [title.node])];
  if (kept !== '') parts.push(box({ margin: '14px 32px 0' }, [paragraph(kept, style, room).node]));
  return sheet(parts, { padding: 0 });
}

/** A cover's width on this piece, where its label starts and how far the second cover stands away. */
const COVER_WIDTH = 250;
const LABEL_TOP = 45;
const LABEL_WIDTH = COVER_WIDTH - 2 * 24;
const COVER_STEP = 140;

/**
 * A cover with its whole title on the paper label.
 *
 * @param cover - the title and color
 * @param titleRoom - how tall the title may be
 * @returns the cover
 */
function coverNode(cover: PieceCover, titleRoom: number): CardNode {
  const room = LABEL_WIDTH - 2 * 10;
  let style: ParagraphStyle = fittingWords(cover.title, { font: 'literata-600', fontSize: 27, lineHeight: 1.2 }, room);
  const heightAt = (wanted: ParagraphStyle) => wrapWords(cover.title, wanted, room).length * wanted.fontSize * wanted.lineHeight;
  while (style.fontSize > 12 && heightAt(style) > titleRoom) style = { ...style, fontSize: style.fontSize - 1 };
  const isPlain = cover.colour === null;
  const label = box(
    {
      position: 'absolute',
      left: 24,
      top: LABEL_TOP,
      width: LABEL_WIDTH,
      flexDirection: 'column',
      alignItems: 'center',
      gap: 12,
      padding: '14px 10px 16px',
      borderRadius: 4,
      background: isPlain ? cardColours.box : PAPER,
    },
    [
      paragraph(cover.title, style, room, { alignItems: 'center' }).node,
      box({ width: 30, height: 3, background: RASPBERRY }),
    ],
  );
  return box(
    {
      position: 'relative',
      width: COVER_WIDTH,
      height: COVER_WIDTH * 1.5,
      borderRadius: 8,
      background: cover.colour ?? cardColours.white,
      border: isPlain ? `1px solid ${cardColours.line}` : 'none',
      boxShadow: '0 18px 40px rgba(42,14,51,0.24)',
    },
    [label],
  );
}

/** One book, or two that overlap, the second one in front. */
function coversPiece(covers: PieceCover[]): CardNode {
  const shown = covers.slice(0, 2);
  // The shorter title stands at the back, where the book in front leaves less room for it.
  if (shown.length === 2 && (shown[0]?.title.length ?? 0) > (shown[1]?.title.length ?? 0)) shown.reverse();
  const isPair = shown.length === 2;
  const placed = shown.map((cover, index) => {
    const isBehind = isPair && index === 0;
    const offset = isPair ? index * COVER_STEP : (PIECE_WIDTH - COVER_WIDTH) / 2;
    const titleRoom = isBehind ? COVER_STEP - LABEL_TOP - 14 - 4 : 220;
    return box({ position: 'absolute', left: offset, top: isPair ? offset : 71 }, [coverNode(cover, titleRoom)]);
  });
  return box({ position: 'relative', flexShrink: 0, width: PIECE_WIDTH, height: INSIDE_HEIGHT }, placed);
}

/** How each kind of piece is drawn. */
const pieceMakers: { [Kind in PagePiece['kind']]: (piece: Extract<PagePiece, { kind: Kind }>) => CardNode } = {
  guide: (piece) => guidePiece(piece.headings),
  names: (piece) => namesPiece(piece.names, piece.meaning),
  prompt: (piece) => promptPiece(piece.name, piece.text),
  readers: (piece) => readersPiece(piece.title, piece.choices),
  talk: (piece) => talkPiece(piece.lines),
  page: storyPagePiece,
  play: (piece) => playPiece(piece.lines),
  recipe: (piece) => recipePiece(piece.name, piece.rows),
  class: classPiece,
  people: (piece) => peoplePiece(piece.names),
  club: (piece) => clubPiece(piece.name, piece.text),
  covers: (piece) => coversPiece(piece.covers),
};

/**
 * Draws a piece.
 *
 * @param piece - what stands beside the words
 * @returns its tree
 */
export function pieceNode<Kind extends PagePiece['kind']>(piece: Extract<PagePiece, { kind: Kind }>): CardNode {
  const draw = pieceMakers[piece.kind as Kind];
  return draw(piece);
}

/**
 * Every word a piece shows, so a picture with a letter that the fonts lack can leave the piece away.
 *
 * @param piece - the piece
 * @returns its texts
 */
export function pieceTexts(piece: PagePiece): string[] {
  const texts: string[] = [];
  const collect = (value: unknown): void => {
    if (typeof value === 'string') texts.push(value);
    else if (Array.isArray(value)) value.forEach(collect);
    else if (typeof value === 'object' && value !== null) Object.values(value).forEach(collect);
  };
  collect(piece);
  return texts;
}
