/**
 * backCoverPng: draws the Story Atlas back cover as a PNG file in the browser (board E32,
 * NEWLOOK-8b: "the back cover as it would print: a 2:3 plum card with the title, logline, blurb
 * and comparable titles in white, and Download PNG under it").
 *
 * The card is drawn at 1200 by 1800 px, four times board E32's 300 px card, so it prints sharp.
 * Its colours are fixed, Revolver #2A0E33 with white words, whatever the theme on screen: it is a
 * file for print and posts, like the QR code (lib/storyQr.ts). Nothing leaves the browser.
 * Who calls it: BackCoverPreview ("Download PNG"). What it calls: wrapLines (below, pure and unit
 * tested in backCoverPng.test.ts), the canvas API and saveBlob in lib/downloadQr.ts.
 */
import { saveBlob } from './downloadQr';

/** The words the card carries; empty parts are left out. */
export interface BackCoverWords {
  title: string;
  logline: string;
  blurb: string;
  /** "For readers of" in the writer's language. */
  forReadersOf: string;
  comparableTitles: string;
  /** The pen name, a middot and the product name (brand config), or '' while it isn't known. */
  byline: string;
}

/** The card's size in pixels: 2:3, four times board E32's 300 px card. */
const cardWidth = 1200;
const cardHeight = 1800;
/** Board E32's 22 px side padding and 24 px top and bottom, times four. */
const sidePadding = 88;
const endPadding = 96;
/** Board E32's 12 px gap between the parts, times four. */
const partGap = 48;
const textWidth = cardWidth - sidePadding * 2;

/** One kind of text on the card: its canvas font and line height (board E32's .backc, × 4). */
interface TextStyle {
  font: string;
  lineHeight: number;
}

const kickerStyle: TextStyle = {
  font: "600 48px 'Inter Variable', Inter, sans-serif",
  lineHeight: 64,
};
const loglineStyle: TextStyle = {
  font: "400 68px 'Literata Variable', Literata, Georgia, serif",
  lineHeight: 104,
};
const blurbStyle: TextStyle = {
  font: "400 60px 'Inter Variable', Inter, sans-serif",
  lineHeight: 88,
};
const smallStyle: TextStyle = {
  font: "400 52px 'Inter Variable', Inter, sans-serif",
  lineHeight: 72,
};

/**
 * Breaks text into lines no wider than the room, at spaces; a line break the writer typed starts
 * a new line. A single word wider than the room keeps a line of its own rather than being cut.
 *
 * @param text - the words
 * @param maxWidth - the room in pixels
 * @param measure - how wide a piece of text is, in pixels
 * @returns the lines, in order (none for empty text)
 */
export function wrapLines(text: string, maxWidth: number, measure: (piece: string) => number) {
  const lines: string[] = [];
  for (const paragraph of text.split('\n')) {
    let line = '';
    for (const word of paragraph.split(/\s+/).filter((piece) => piece !== '')) {
      const longer = line === '' ? word : `${line} ${word}`;
      // The word fits on this line, or the line is empty and the word must go somewhere.
      if (line === '' || measure(longer) <= maxWidth) {
        line = longer;
        continue;
      }
      lines.push(line);
      line = word;
    }
    if (line !== '') lines.push(line);
  }
  return lines;
}

/**
 * Writes lines of one style from a top edge and says where the next part starts.
 *
 * @returns the y position just under the last line
 */
function drawLines(
  drawing: CanvasRenderingContext2D,
  lines: string[],
  style: TextStyle,
  top: number,
) {
  drawing.font = style.font;
  lines.forEach((line, index) =>
    drawing.fillText(line, sidePadding, top + index * style.lineHeight),
  );
  return top + lines.length * style.lineHeight;
}

/**
 * Draws the top of the card: the title as a kicker (capitals, spaced), the logline, the blurb.
 *
 * @returns nothing; it draws on the canvas
 */
function drawTop(drawing: CanvasRenderingContext2D, words: BackCoverWords) {
  const measure = (piece: string) => drawing.measureText(piece).width;
  // The title: capitals with the eyebrow's 0.18em spacing where the browser can space letters.
  drawing.font = kickerStyle.font;
  drawing.letterSpacing = '8.64px';
  let top = drawLines(
    drawing,
    wrapLines(words.title.toUpperCase(), textWidth, measure),
    kickerStyle,
    endPadding,
  );
  drawing.letterSpacing = '0px';
  for (const [text, style] of [
    [words.logline, loglineStyle],
    [words.blurb, blurbStyle],
  ] as const) {
    if (text.trim() === '') continue;
    drawing.font = style.font;
    top = drawLines(drawing, wrapLines(text, textWidth, measure), style, top + partGap);
  }
}

/**
 * Draws the foot of the card from the bottom up: "For readers of" with the comparable titles,
 * then the byline, as board E32 pins them to the bottom.
 *
 * @returns nothing; it draws on the canvas
 */
function drawFoot(drawing: CanvasRenderingContext2D, words: BackCoverWords) {
  drawing.font = smallStyle.font;
  const measure = (piece: string) => drawing.measureText(piece).width;
  const comparable =
    words.comparableTitles.trim() === ''
      ? []
      : wrapLines(`${words.forReadersOf} ${words.comparableTitles}`, textWidth, measure);
  const byline = words.byline === '' ? [] : wrapLines(words.byline, textWidth, measure);
  const footLines = comparable.length + byline.length;
  const gap = comparable.length > 0 && byline.length > 0 ? partGap : 0;
  const footTop = cardHeight - endPadding - footLines * smallStyle.lineHeight - gap;
  const afterComparable = drawLines(drawing, comparable, smallStyle, footTop);
  drawLines(drawing, byline, smallStyle, afterComparable + gap);
}

/**
 * Draws the back cover and saves it as a PNG file.
 *
 * @param words - what the card carries
 * @param fileName - the name the file is saved under
 * @returns when the file has been handed to the browser
 * Errors: throws when the browser can't draw on a canvas or make the file.
 */
export async function downloadBackCoverPng(words: BackCoverWords, fileName: string): Promise<void> {
  // Step 1: wait for the fonts the card uses, so the file isn't drawn in a fallback font.
  await document.fonts.ready;
  const canvas = document.createElement('canvas');
  canvas.width = cardWidth;
  canvas.height = cardHeight;
  const drawing = canvas.getContext('2d');
  if (drawing === null) throw new Error('The back cover could not be drawn.');
  // Step 2: the plum card, then the words in white, each line's top at its y.
  drawing.fillStyle = '#2a0e33';
  drawing.fillRect(0, 0, cardWidth, cardHeight);
  drawing.fillStyle = '#ffffff';
  drawing.textBaseline = 'top';
  drawTop(drawing, words);
  drawFoot(drawing, words);
  // Step 3: make the file and save it.
  const blob = await new Promise<Blob | null>((resolve) => canvas.toBlob(resolve, 'image/png'));
  if (blob === null) throw new Error('The back cover could not be drawn.');
  saveBlob(blob, fileName);
}
