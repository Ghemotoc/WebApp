/**
 * The size of a title we draw on a cover (story S1-E1-03; DoD design rules, covers).
 *
 * The rule: every cover where we draw the title shows the full title, with no ellipsis, line
 * clamp or clipping. Titles wrap on spaces and keep their look's one size whatever their length;
 * a title shrinks only when it would run past the room its look gives it (on a Label cover, the
 * label may grow down to 12% from the cover's bottom), and then just enough to fit (Robert, DESIGN
 * card, 26 Nov 2026, 21:07 UTC: titles no longer change size with length; it replaces the length
 * steps of 16 Oct 2026). The room holds the writer's line too. Past the limit the text gets
 * smaller, a word never breaks and the writer never falls off the cover (Robert, 24 Dec 2026,
 * 18:07 UTC, after "Yttrandefrihe / t" on the Swedish home page; S1-E3-21). This replaces the
 * 11 px stop: a title now aims for 8 px or more, and the label grows a little further to keep it
 * there (Sasha, DESIGN, the same evening), but it goes smaller still rather than break. The covers
 * size their titles in cqi, and coverTitleFits() works out how far a title must shrink at each
 * cover width.
 * Who calls it: DrawnCover (src/components/covers/DrawnCover.tsx), which every cover goes through
 * (S1-E3-01), and StoryCoverArt's paper label on a Picture cover.
 */

/** The smallest size a title may take on the EPUB picture (DoD), which is 1000 px wide. */
export const MINIMUM_COVER_TITLE_SIZE = 11;

/**
 * Works out the font size for a title drawn on a cover outside the browser's cover box (the EPUB
 * picture): the base size, shrunk only as far as the caller's fits() check needs.
 *
 * @param baseSize - the look's one size, in pixels
 * @param fits - says whether the title fits its room at a given size
 * @returns the font size in pixels, never below 11
 */
export function coverTitleSize(baseSize: number, fits: (size: number) => boolean): number {
  // Step down a pixel at a time from the one size, only while the title is too big for its room.
  let size = baseSize;
  while (size > MINIMUM_COVER_TITLE_SIZE && !fits(size)) size -= 1;
  return Math.max(MINIMUM_COVER_TITLE_SIZE, size);
}

/** The three places a drawn cover sets its title (DrawnCover's looks; a Picture uses the label). */
export type CoverTitleLook = 'label' | 'big_title' | 'initial';

/** The four title fonts a writer can pick (CoverTitleFont in coverDesigns.ts). */
export type CoverTitleFontKey = 'reading' | 'display' | 'sans' | 'hand';

/**
 * The room each look gives its title, in cqi (1% of the cover's width; a 2:3 cover is 150 tall):
 * the title's one size, the width and height it may fill and its line height. They mirror
 * index.css (cover-label, cover-big, cover-initial), which follow board Q01 (kit/ag.css .cv b,
 * .cv.bigt b and .cv .ini; NEWLOOK-1b re-check, 5 Dec 2026).
 * wordsHeight is the room the title and the writer's line share, down to the look's lowest point
 * (S1-E3-21: the title used to take all of its height and push the writer off the cover).
 * - Label: 80.8 wide less 4 padding each side; the title's one size is 12 (Robert, 13 Dec 2026:
 *   "titles also bigger"; 10 on board Q01 before). The label starts 12% from the top (18) and may
 *   grow down to 12% from the bottom (132), so it is at most 114 tall; less 5 padding top and
 *   bottom, the title and the writer share 104 (Robert, DESIGN card, 26 Nov 2026, 21:07 UTC).
 *   Its lines are 1.25 tall.
 * - Big title: 100 wide less 9 each side, from 13.5 down to the pen name's line at the foot
 *   (5% up and 5.2 × 1.3 tall), about 122; with the writer, down to 5% from the foot, 129. Its
 *   lines are 1.04 tall.
 * - Initial: the Big title's words, above the big letter, whose top sits at 62 (112 tall, 16%
 *   below the foot), so about 48.
 */
const roomForTitle: Record<
  CoverTitleLook,
  { baseSize: number; width: number; height: number; wordsHeight: number; lineHeight: number }
> = {
  label: { baseSize: 12, width: 72.8, height: 104, wordsHeight: 104, lineHeight: 1.25 },
  big_title: { baseSize: 17, width: 82, height: 122, wordsHeight: 129, lineHeight: 1.04 },
  initial: { baseSize: 17, width: 82, height: 48, wordsHeight: 129, lineHeight: 1.04 },
};

/** How wide one letter is, in em, by kind. */
interface LetterWidths {
  /** An ordinary lower-case Latin letter, a digit or a sign. */
  lower: number;
  /** One of the lower-case Latin letters with a round or double stem, such as p, k, n and u. */
  roomy: number;
  /** An ordinary lower-case Cyrillic or Greek letter. */
  cyrillic: number;
  /** One of the wide lower-case letters. */
  wide: number;
  /** A capital. */
  upper: number;
  /** One of the wide capitals, such as M and W. */
  wideUpper: number;
}

/**
 * How wide one letter is in each font, in em, by kind of letter. Measured in Chromium letter by
 * letter on 24 Dec 2026 (S1-E3-21), then rounded up within each kind, so the longest word of a
 * title never needs more room than the estimate. Before, one figure stood for every ordinary
 * letter, and words full of wide ones, such as "pepparkaksgubbar" and "Wendungen", still broke.
 * The display option draws Literata at 700 since the new look (index.css, data-title-font).
 */
const letterWidths: Record<CoverTitleFontKey, LetterWidths> = {
  reading: { lower: 0.56, roomy: 0.67, cyrillic: 0.68, wide: 0.99, upper: 0.82, wideUpper: 1.1 },
  display: { lower: 0.57, roomy: 0.67, cyrillic: 0.68, wide: 0.99, upper: 0.82, wideUpper: 1.1 },
  sans: { lower: 0.57, roomy: 0.62, cyrillic: 0.64, wide: 0.9, upper: 0.76, wideUpper: 1.03 },
  hand: { lower: 0.62, roomy: 0.72, cyrillic: 0.66, wide: 1.11, upper: 1.2, wideUpper: 1.58 },
};

/** The lower-case Latin letters a little wider than e, a and s. */
const roomyLetters = new Set('bdghknpquvüùúûñßþđ');

/**
 * The lower-case letters about one and a half times as wide as the rest: m and w, the joined
 * letters æ and œ, and Cyrillic's wide ones (S1-E3-21, measured on 24 Dec 2026).
 */
const wideLetters = new Set('mwæœжшщюыфмњљ');

/** The capitals wider than the rest, Latin and Cyrillic. */
const wideCapitals = new Set('MWÆŒЖШЩЮЫМЉЊ');

/** Cyrillic and Greek letters, a little wider than Latin ones. */
const cyrillicOrGreek = /[\p{Script=Cyrillic}\p{Script=Greek}]/u;

/** A letter of any script beyond those, such as Chinese, Korean or Tamil: about one em wide. */
const letterOfAnotherScript = /[^\p{Script=Latin}\p{Script=Cyrillic}\p{Script=Greek}\P{L}]/u;

/** A little extra width per word, for the letters just above their kind's figure. */
const SAFETY = 1.04;

/**
 * How wide one letter is, in em: a letter of another script, a capital, a wide or a roomy
 * lower-case letter, a Cyrillic or Greek one or any other.
 *
 * @param letter - one letter
 * @param widths - the font's widths
 * @returns the width in em
 */
function letterWidthInEm(letter: string, widths: LetterWidths): number {
  if (letterOfAnotherScript.test(letter)) return 1;
  if (wideCapitals.has(letter)) return widths.wideUpper;
  if (letter !== letter.toLowerCase()) return widths.upper;
  if (wideLetters.has(letter)) return widths.wide;
  if (roomyLetters.has(letter)) return widths.roomy;
  if (cyrillicOrGreek.test(letter)) return widths.cyrillic;
  return widths.lower;
}

/**
 * Estimates how wide a word is, in em.
 *
 * @param word - one word of the title
 * @param font - the title font
 * @returns the width in em
 */
function wordWidthInEm(word: string, font: CoverTitleFontKey): number {
  const widths = letterWidths[font];
  let total = 0;
  // Letters differ in width, so each counts by its kind.
  for (const letter of Array.from(word)) {
    total += letterWidthInEm(letter, widths);
  }
  return total * SAFETY;
}

/**
 * Counts the lines a title takes when it wraps on spaces at a given line width.
 *
 * @param wordWidths - each word's width in em
 * @param lineWidth - the line's width in em
 * @param spaceWidth - a space's width in em
 * @returns the number of lines
 */
function linesFor(wordWidths: number[], lineWidth: number, spaceWidth: number): number {
  let lines = 1;
  let used = 0;
  for (const width of wordWidths) {
    // The word fits after a space on this line, or it starts the next one.
    const needed = used === 0 ? width : used + spaceWidth + width;
    if (needed <= lineWidth || used === 0) {
      used = needed;
    } else {
      lines += 1;
      used = width;
    }
  }
  return lines;
}

/**
 * Splits words on white space, as the browser wraps them. Chinese and Japanese have no spaces and
 * wrap after any character, so each character counts as a word of its own (S1-E3-21).
 *
 * @param words - a title or a name
 * @param font - the font it is drawn in
 * @returns each word's width in em
 */
function wordWidthsOf(words: string, font: CoverTitleFontKey): number[] {
  return words
    .trim()
    .split(/\s+|(?=[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}])/u)
    .map((word) => wordWidthInEm(word, font));
}

/**
 * The step a title's size takes so the whole title fits its cover (CALM-4 break test, 20 Nov
 * 2026: one long word such as "Neîmblânzitele" ran past the edge of a Big title or Initial cover,
 * and a long title pushed the pen name off the foot of a Big title cover).
 *
 * It starts from 1, the look's one size whatever the title's length, and steps down only until
 * the longest word fits one line and every line fits the room the look gives its title (Robert,
 * DESIGN card, 26 Nov 2026, 21:07 UTC). The CSS multiplies the look's size by it (--fit).
 *
 * @param title - the full story title
 * @param look - where the cover sets its title
 * @param font - the title font
 * @param writerHeight - the height the writer's line takes under the title, in cqi; 0 for none
 *   (under 0 when the look may give more room than usual)
 * @returns the multiplier, between 0.3 and 1
 */
export function coverTitleFit(
  title: string,
  look: CoverTitleLook,
  font: CoverTitleFontKey,
  writerHeight = 0,
): number {
  const room = roomForTitle[look];
  const roomHeight = Math.min(
    Math.max(room.height, room.height - writerHeight),
    room.wordsHeight - writerHeight,
  );
  const wordWidths = wordWidthsOf(title, font);
  const spaceWidth = letterWidths[font].lower * 0.5;

  // Step down from the one size, 0.02 at a time, only while the title doesn't fit.
  let fit = 1;
  while (fit > 0.3) {
    const size = room.baseSize * fit;
    const lineWidth = room.width / size;
    const longestFits = Math.max(...wordWidths) <= lineWidth;
    const height = linesFor(wordWidths, lineWidth, spaceWidth) * room.lineHeight * size;
    if (longestFits && height <= roomHeight) return Math.round(fit * 100) / 100;
    fit -= 0.02;
  }
  return 0.3;
}

/**
 * The room the writer's line has under the title, in cqi: its one size and the line's width
 * (index.css .cover-words-by). Smaller than the title (Robert, 13 Dec 2026: "the names of the
 * writers smaller").
 */
const roomForWriter: Record<CoverTitleLook, { baseSize: number; width: number }> = {
  label: { baseSize: 6, width: 72.8 },
  big_title: { baseSize: 6.5, width: 82 },
  initial: { baseSize: 6.5, width: 82 },
};

/** A pen name with spaces may wrap to two lines at most (app label rule, 12 Dec 2026). */
const MOST_WRITER_LINES = 2;

/**
 * The step the writer's name takes so it always fits and never splits inside a word (Robert,
 * 13 Dec 2026: "maybe a rule should be to always fit - so names never split", after "Shakespear /
 * e" broke on a phone). It starts from 1 and steps down until the longest word fits one line and
 * the whole name fits two lines. The CSS multiplies the line's size by it (--writer-fit) and still
 * never goes below its floor; past the floor a name is cut with "…" (an @username) rather than
 * broken (index.css .cover-words-by).
 *
 * @param name - the pen name, @username or a classic's author
 * @param look - where the cover sets its words
 * @returns the multiplier, between 0.3 and 1
 */
export function coverWriterFit(name: string, look: CoverTitleLook): number {
  const room = roomForWriter[look];
  // The writer line is Inter 400; the sans widths (measured at 700) err on the small side.
  const wordWidths = wordWidthsOf(name, 'sans');
  const spaceWidth = letterWidths.sans.lower * 0.5;

  // Step down from the one size, 0.02 at a time, only while the name doesn't fit.
  let fit = 1;
  while (fit > 0.3) {
    const lineWidth = room.width / (room.baseSize * fit);
    const longestFits = Math.max(...wordWidths) <= lineWidth;
    const lines = linesFor(wordWidths, lineWidth, spaceWidth);
    if (longestFits && lines <= MOST_WRITER_LINES) return Math.round(fit * 100) / 100;
    fit -= 0.02;
  }
  return 0.3;
}

/** The writer's line is never drawn smaller than this, in pixels (index.css .cover-words-by). */
const SMALLEST_WRITER_SIZE = 9;

/** Past the 9 px floor, several authors together stop after this many lines (index.css). */
const MOST_DRAWN_WRITER_LINES = 3;

/**
 * How tall the writer's line is under the title, in cqi: the 1em gap, the raspberry line with
 * 0.9em under it, then the name's lines, each 1.3 tall (index.css .cover-words-by).
 *
 * A small cover holds the name at 9 px, which is a larger share of the cover than its usual 6%,
 * so the narrower the cover, the more room the writer takes from the title.
 *
 * @param writerName - the name under the title, if the place passes one
 * @param look - where the cover sets its words
 * @param coverWidth - the narrowest width this must fit, in pixels
 * @returns the height in cqi, 0 when no name is drawn
 */
function writerHeightInCqi(
  writerName: string | undefined,
  look: CoverTitleLook,
  coverWidth: number,
): number {
  if (writerName === undefined || writerName.trim() === '') return 0;
  const room = roomForWriter[look];
  const smallestSize = (SMALLEST_WRITER_SIZE * 100) / coverWidth;
  const size = Math.max(room.baseSize * coverWriterFit(writerName, look), smallestSize);
  const wordWidths = wordWidthsOf(writerName, 'sans');
  const allLines = linesFor(wordWidths, room.width / size, letterWidths.sans.lower * 0.5);
  const lines = Math.min(allLines, MOST_DRAWN_WRITER_LINES);
  // The raspberry line is 1.5 px.
  const ruleHeight = 150 / coverWidth;
  return size * (1 + 0.9 + 1.3 * lines) + ruleHeight;
}

/** The title's step at each range of cover widths; index.css picks one with container queries. */
export interface CoverTitleFits {
  /** Covers of 150 px and wider (--fit). */
  wide: number;
  /** Covers from 100 to 149 px (--fit-small). */
  small: number;
  /** Covers from 80 to 99 px (--fit-tiny). */
  tiny: number;
  /** Covers from 64 to 79 px, which show the title alone (--fit-alone); under 64 px, no words. */
  alone: number;
}

/** The size a title on the site aims to stay at or above, in pixels (Sasha, 24 Dec 2026). */
const SMALLEST_AIM = 8;

/** How much further down a label may grow to keep a title at SMALLEST_AIM, in cqi. */
const EXTRA_LABEL_ROOM = 13;

/**
 * The title's step on covers of one width.
 *
 * @param coverWidth - the width in pixels
 * @param writerName - the name under the title, or undefined for none
 * @returns the step
 */
function titleFitAtWidth(
  coverWidth: number,
  [title, look, font, writerName]: Parameters<typeof coverTitleFits>,
): number {
  // Step 1: the look's usual room, less the writer's line.
  const writerHeight = writerHeightInCqi(writerName, look, coverWidth);
  const usualFit = coverTitleFit(title, look, font, writerHeight);
  const aimedFit = (SMALLEST_AIM * 100) / coverWidth / roomForTitle[look].baseSize;
  if (look !== 'label' || usualFit >= aimedFit) return usualFit;
  // Step 2: a title under 8 px lets the label grow, only as far as it takes to reach 8 px.
  const roomierFit = coverTitleFit(title, look, font, writerHeight - EXTRA_LABEL_ROOM);
  const cappedFit = Math.floor(Math.min(aimedFit, roomierFit) * 100) / 100;
  return Math.max(usualFit, cappedFit);
}

/**
 * The title's step with the writer's line under it, for every width a cover is drawn at (S1-E3-21;
 * Robert, 24 Dec 2026). The site doesn't know a cover's width in advance, so this gives one step
 * per range, each worked out at the range's narrowest width, where the writer takes the most room.
 *
 * @param title - the full story title
 * @param look - where the cover sets its title
 * @param font - the title font
 * @param writerName - the name under the title, if the place passes one
 * @returns the four steps
 */
export function coverTitleFits(
  title: string,
  look: CoverTitleLook,
  font: CoverTitleFontKey,
  writerName?: string,
): CoverTitleFits {
  return {
    wide: titleFitAtWidth(150, [title, look, font, writerName]),
    small: titleFitAtWidth(100, [title, look, font, writerName]),
    tiny: titleFitAtWidth(80, [title, look, font, writerName]),
    alone: titleFitAtWidth(64, [title, look, font]),
  };
}

/**
 * The same steps as the CSS variables index.css reads.
 *
 * @returns the variables, for a style attribute
 */
export function coverTitleFitVariables(
  ...cover: Parameters<typeof coverTitleFits>
): Record<string, string> {
  const fits = coverTitleFits(...cover);
  return {
    '--fit': String(fits.wide),
    '--fit-small': String(fits.small),
    '--fit-tiny': String(fits.tiny),
    '--fit-alone': String(fits.alone),
  };
}

/** How much room an anthem's flag gets on a cover (ANTHEM-FLAGS-1, board B24). */
export type CoverFlagRoom = 'full' | 'narrow' | 'none';

/**
 * Where the words end, in cqi from the cover's top: the title at its fitted size and the
 * writer's line under it. It mirrors index.css (cover-label, cover-big, cover-words-by).
 *
 * @param title - the full title
 * @param look - where the cover sets its title
 * @param font - the title font
 * @param writerName - the name under the title, if the place passes one
 * @returns the height of the words' bottom edge, in cqi (the cover is 150 tall)
 */
function wordsBottomInCqi(
  title: string,
  look: CoverTitleLook,
  font: CoverTitleFontKey,
  writerName: string | undefined,
): number {
  const room = roomForTitle[look];
  const writerHeight = writerHeightInCqi(writerName, look, 150);
  const size = room.baseSize * coverTitleFit(title, look, font, writerHeight);
  const lines = linesFor(
    wordWidthsOf(title, font),
    room.width / size,
    letterWidths[font].lower * 0.5,
  );
  // The label starts 18 down with 5 padding above and below; Big title and Initial start 13.5 down.
  const top = look === 'label' ? 18 + 5 : 13.5;
  const bottomPadding = look === 'label' ? 5 : 0;
  return top + lines * room.lineHeight * size + writerHeight + bottomPadding;
}

/**
 * Whether an anthem's flag fits under the words on a cover of 96 px or more (Robert's thread,
 * 16 Dec 2026, board B24: "a long title wins"). The flag box is 40 wide and 26.7 tall, 15% of the
 * height (22.5) from the foot, so its top sits at 100.8; narrowed to 28 wide it is 18.7 tall and
 * its top sits at 108.8. The words need a 4 gap above the flag; when even the narrow flag would
 * touch them, the cover draws no flag. Smaller covers show the title only or nothing (index.css),
 * so they always have room.
 *
 * @param title - the full title
 * @param look - where the cover sets its title
 * @param font - the title font
 * @param writerName - the name under the title, if the place passes one
 * @returns full, narrow or none
 */
export function coverFlagRoom(
  title: string,
  look: CoverTitleLook,
  font: CoverTitleFontKey,
  writerName?: string,
): CoverFlagRoom {
  const wordsBottom = wordsBottomInCqi(title, look, font, writerName) + 4;
  if (wordsBottom <= 100.8) return 'full';
  if (wordsBottom <= 108.8) return 'narrow';
  return 'none';
}
