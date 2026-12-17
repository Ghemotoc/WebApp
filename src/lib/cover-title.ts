/**
 * The size of a title we draw on a cover (story S1-E1-03; DoD design rules, covers).
 *
 * The rule: every cover where we draw the title shows the full title, with no ellipsis, line
 * clamp or clipping. Titles wrap on spaces and keep their look's one size whatever their length;
 * a title shrinks only when it would run past the room its look gives it (on a Label cover, the
 * label may grow down to 12% from the cover's bottom), and then just enough to fit, never below
 * 11 px (Robert, DESIGN card, 26 Nov 2026, 21:07 UTC: titles no longer change size with length;
 * it replaces the length steps of 16 Oct 2026). The covers size their titles in cqi, and
 * coverTitleFit() works out how far a title must shrink.
 * Who calls it: DrawnCover (src/components/covers/DrawnCover.tsx), which every cover goes through
 * (S1-E3-01), and StoryCoverArt's paper label on a Picture cover.
 */

/** The smallest size a drawn cover title may use (DoD). */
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
 * - Label: 80.8 wide less 4 padding each side; the title's one size is 12 (Robert, 13 Dec 2026:
 *   "titles also bigger"; 10 on board Q01 before). The label starts 12% from the top (18) and may
 *   grow down to 12% from the bottom (132), so it is at most 114 tall; less 5 padding top and
 *   bottom, the title has 104 (Robert, DESIGN card, 26 Nov 2026, 21:07 UTC). It holds the title
 *   alone. Its lines are 1.25 tall.
 * - Big title: 100 wide less 9 each side, from 13.5 down to the pen name's line at the foot
 *   (5% up and 5.2 × 1.3 tall), about 122. Its lines are 1.04 tall.
 * - Initial: the Big title's words, above the big letter, whose top sits at 62 (112 tall, 16%
 *   below the foot), so about 48.
 */
const roomForTitle: Record<
  CoverTitleLook,
  { baseSize: number; width: number; height: number; lineHeight: number }
> = {
  label: { baseSize: 12, width: 72.8, height: 104, lineHeight: 1.25 },
  big_title: { baseSize: 17, width: 82, height: 122, lineHeight: 1.04 },
  initial: { baseSize: 17, width: 82, height: 48, lineHeight: 1.04 },
};

/**
 * How wide one letter is in each font, in em: lower case, the two wide lower-case letters m and
 * w, and capitals. Measured in Chromium on 20 Nov 2026 (CALM-4 break test) on wide words such as
 * "Neîmblânzitele" and "MAMMOTH", then rounded up, so the estimate errs on the small side.
 * The wide letters were added in the NEWLOOK-1b break test (4 Dec 2026): counted as ordinary
 * letters, "Moth Summer" on a 160 px Big title cover broke as "Summe / r" in the variable
 * Literata, where m is 0.93 em and w 0.88 em on average, against 0.57 em for the other letters.
 */
const letterWidths: Record<CoverTitleFontKey, { lower: number; wide: number; upper: number }> = {
  reading: { lower: 0.56, wide: 0.94, upper: 0.82 },
  display: { lower: 0.53, wide: 0.93, upper: 0.78 },
  sans: { lower: 0.53, wide: 0.88, upper: 0.78 },
  hand: { lower: 0.64, wide: 1.0, upper: 1.1 },
};

/** The lower-case letters about one and a half times as wide as the rest. */
const wideLetters = new Set(['m', 'w']);

/** A little extra width per word, for kerning and the measurement's rounding. */
const SAFETY = 1.08;

/**
 * How wide one letter is, in em: a capital, a wide lower-case letter or any other.
 *
 * @param letter - one letter
 * @param widths - the font's widths
 * @returns the width in em
 */
function letterWidthInEm(
  letter: string,
  widths: { lower: number; wide: number; upper: number },
): number {
  if (letter !== letter.toLowerCase()) return widths.upper;
  if (wideLetters.has(letter)) return widths.wide;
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
  // Capitals, m and w are wider than the other lower-case letters, so count them apart.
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
 * The step a title's size takes so the whole title fits its cover (CALM-4 break test, 20 Nov
 * 2026: one long word such as "Neîmblânzitele" ran past the edge of a Big title or Initial cover,
 * and a long title pushed the pen name off the foot of a Big title cover).
 *
 * It starts from 1, the look's one size whatever the title's length, and steps down only until
 * the longest word fits one line and every line fits the room the look gives its title (Robert,
 * DESIGN card, 26 Nov 2026, 21:07 UTC). The CSS multiplies the look's size
 * by it (--fit) and still never goes below 11 px; past that, a word too long for the line breaks
 * (overflow-wrap in index.css) rather than being cut off.
 *
 * @param title - the full story title
 * @param look - where the cover sets its title
 * @param font - the title font
 * @returns the multiplier, between 0.3 and 1
 */
export function coverTitleFit(
  title: string,
  look: CoverTitleLook,
  font: CoverTitleFontKey,
): number {
  const room = roomForTitle[look];
  const wordWidths = title
    .trim()
    .split(/\s+/)
    .map((word) => wordWidthInEm(word, font));
  const spaceWidth = letterWidths[font].lower * 0.5;

  // Step down from the one size, 0.02 at a time, only while the title doesn't fit.
  let fit = 1;
  while (fit > 0.3) {
    const size = room.baseSize * fit;
    const lineWidth = room.width / size;
    const longestFits = Math.max(...wordWidths) <= lineWidth;
    const height = linesFor(wordWidths, lineWidth, spaceWidth) * room.lineHeight * size;
    if (longestFits && height <= room.height) return Math.round(fit * 100) / 100;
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
  const wordWidths = name
    .trim()
    .split(/\s+/)
    .map((word) => wordWidthInEm(word, 'sans'));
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
  const fit = coverTitleFit(title, look, font);
  const size = room.baseSize * fit;
  const wordWidths = title
    .trim()
    .split(/\s+/)
    .map((word) => wordWidthInEm(word, font));
  const lines = linesFor(wordWidths, room.width / size, letterWidths[font].lower * 0.5);
  // The label starts 18 down with 5 padding above and below; Big title and Initial start 13.5 down.
  const top = look === 'label' ? 18 + 5 : 13.5;
  const bottomPadding = look === 'label' ? 5 : 0;
  let writerHeight = 0;
  if (writerName !== undefined && writerName.trim() !== '') {
    // 1em gap, the raspberry line with 0.9em under it, then one or two lines 1.3 tall.
    const writerSize = roomForWriter[look].baseSize * coverWriterFit(writerName, look);
    writerHeight = writerSize * (1 + 0.9 + 1.3 * MOST_WRITER_LINES) + 1;
  }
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
