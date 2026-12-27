/**
 * Draws a classic's cover as a picture for the downloaded file (story S1-E5-31; board B29c, page 1).
 *
 * It draws what DrawnCover shows on the site, on the browser's canvas: the colour, the pattern and
 * the paper label with the title, the raspberry line and the author. Every classic's cover is that
 * one look: the database gives a classic a drawn cover in the Label style (migration
 * …_classic_plain_covers.sql). An official national anthem also carries its flag (ANTHEM-FLAGS-1).
 * The members' own EPUB cover (src/features/data-export/lib/epubCover.ts) is older and different.
 * All sizes are in "cqi", 1% of the cover's width, as in src/styles/index.css (.cover-label).
 * Who calls it: downloadClassic.ts. jsdom has no canvas, so e2e/classic-download.spec.ts looks at
 * the result; the line breaking is tested in coverLines.test.ts.
 */
import { resolveCoverChoice, type CoverSource } from '@/components/covers/automaticCover';
import { coverArtwork } from '@/components/covers/coverArtwork';
import {
  coverDesignByKey,
  coverPalette,
  type DrawnCoverChoice,
} from '@/components/covers/coverDesigns';
import { anthemFlagAddress, anthemFlagRatio } from '@/lib/anthemFlags';
import type { BookCoverPicture } from '@/lib/book-file/bookFileTypes';
import { coverFlagRoom } from '@/lib/cover-title';

import { fitCoverLines, type CoverLines } from './coverLines';

/** 1% of the cover's width in pixels; the cover is 2:3, so 100 by 150 of these. */
const cqi = 12;
const coverWidth = 100 * cqi;
const coverHeight = 150 * cqi;

/** The label's place and colours (index.css .cover-label and .cover-words-by). */
const label = {
  left: 9.6 * cqi,
  top: 18 * cqi,
  width: 80.8 * cqi,
  paddingTop: 5 * cqi,
  textWidth: 72.8 * cqi,
  /** From 12% under the cover's top to 12% above its foot, less the padding. */
  textHeight: 104 * cqi,
  corner: 2 * cqi,
  paper: '#FFFDF8',
  ink: '#2A0E33',
  line: '#CA064B',
};
const titleSize = 12 * cqi;
const titleLineHeight = 1.25;
const authorSize = 6 * cqi;
const authorLineHeight = 1.3;
/** The room above the raspberry line and under it, as multiples of the author's size. */
const gapAboveLine = 1;
const gapUnderLine = 0.9;
const lineThickness = 0.7 * cqi;

/** What the cover needs to know about the book. */
export interface ClassicCover extends CoverSource {
  title: string;
  author: string;
}

/** The title and the author on their lines, and how tall the label's words are. */
interface LabelWords {
  title: CoverLines;
  author: CoverLines;
  height: number;
}

/** A font for the canvas: the site's own list, so a Japanese title finds its letters too. */
function fontAt(size: number, kind: 'title' | 'author'): string {
  const styles = getComputedStyle(document.documentElement);
  const family = styles.getPropertyValue(kind === 'title' ? '--font-story' : '--font-body').trim();
  const weight = kind === 'title' ? 600 : 400;
  return `${String(weight)} ${String(size)}px ${family === '' ? 'serif' : family}`;
}

/** The pattern in the accent colour: 100 by 160, its foot on the cover's foot. */
function drawPattern(context: CanvasRenderingContext2D, choice: DrawnCoverChoice): void {
  const artwork = coverArtwork(coverDesignByKey(choice.design).kind);
  context.save();
  context.scale(cqi, cqi);
  context.translate(0, -10);
  context.fillStyle = coverPalette[choice.accent];
  context.strokeStyle = coverPalette[choice.accent];
  context.lineWidth = artwork.strokeWidth;
  context.lineCap = 'round';
  context.lineJoin = 'round';
  if (artwork.fillPath !== '') context.fill(new Path2D(artwork.fillPath));
  if (artwork.strokePath !== '') context.stroke(new Path2D(artwork.strokePath));
  context.restore();
}

/** Sets the words: the author first, then the title in the height that is left. */
function setWords(context: CanvasRenderingContext2D, cover: ClassicCover): LabelWords {
  const measureIn = (kind: 'title' | 'author') => (text: string, size: number) => {
    context.font = fontAt(size, kind);
    return context.measureText(text).width;
  };
  const author = fitCoverLines(
    cover.author,
    {
      size: authorSize,
      width: label.textWidth,
      height: authorSize * authorLineHeight * 2,
      lineHeight: authorLineHeight,
    },
    measureIn('author'),
  );
  const authorHeight =
    author.size * (gapAboveLine + gapUnderLine + author.lines.length * authorLineHeight) +
    lineThickness;
  const title = fitCoverLines(
    cover.title,
    {
      size: titleSize,
      width: label.textWidth,
      height: label.textHeight - authorHeight,
      lineHeight: titleLineHeight,
    },
    measureIn('title'),
  );
  return {
    title,
    author,
    height: title.lines.length * title.size * titleLineHeight + authorHeight,
  };
}

/** Writes centred lines from a height down and says where the next thing starts. */
function writeLines(
  context: CanvasRenderingContext2D,
  words: CoverLines,
  top: number,
  lineHeight: number,
): number {
  const step = words.size * lineHeight;
  words.lines.forEach((line, index) => {
    context.fillText(line, coverWidth / 2, top + step * (index + 0.5));
  });
  return top + step * words.lines.length;
}

/** The paper label with the title, the raspberry line and the author. */
function drawLabel(context: CanvasRenderingContext2D, cover: ClassicCover): void {
  const words = setWords(context, cover);
  // Step 1: the paper.
  context.fillStyle = label.paper;
  context.beginPath();
  context.roundRect(
    label.left,
    label.top,
    label.width,
    words.height + label.paddingTop * 2,
    label.corner,
  );
  context.fill();
  // Step 2: the title.
  context.fillStyle = label.ink;
  context.textAlign = 'center';
  context.textBaseline = 'middle';
  context.font = fontAt(words.title.size, 'title');
  const titleFoot = writeLines(context, words.title, label.top + label.paddingTop, titleLineHeight);
  // Step 3: the short raspberry line, a fifth of the label's text width.
  const lineTop = titleFoot + words.author.size * gapAboveLine;
  const lineWidth = label.textWidth / 5;
  context.fillStyle = label.line;
  context.fillRect((coverWidth - lineWidth) / 2, lineTop, lineWidth, lineThickness);
  // Step 4: the author.
  context.fillStyle = label.ink;
  context.font = fontAt(words.author.size, 'author');
  const authorTop = lineTop + lineThickness + words.author.size * gapUnderLine;
  writeLines(context, words.author, authorTop, authorLineHeight);
}

/** An official anthem's flag under the label, in its own shape (index.css .cover-flag). */
async function drawFlag(
  context: CanvasRenderingContext2D,
  cover: ClassicCover,
  countryCode: string,
): Promise<void> {
  const room = coverFlagRoom(cover.title, 'label', 'reading', cover.author);
  if (room === 'none') return;
  const flag = new Image();
  flag.src = anthemFlagAddress(countryCode);
  await flag.decode();
  const [boxWidth, boxHeight] = room === 'full' ? [40 * cqi, 26.7 * cqi] : [28 * cqi, 18.7 * cqi];
  const ratio = anthemFlagRatio(countryCode);
  const width = Math.min(boxWidth, boxHeight * ratio);
  const height = width / ratio;
  const top = coverHeight - 22.5 * cqi - height;
  context.drawImage(flag, (coverWidth - width) / 2, top, width, height);
}

/** The canvas as a JPEG, which both file makers take. */
async function jpegOf(canvas: HTMLCanvasElement): Promise<BookCoverPicture> {
  const blob = await new Promise<Blob | null>((resolve) => {
    canvas.toBlob(resolve, 'image/jpeg', 0.9);
  });
  if (blob === null) throw new Error('This browser cannot save the cover as a picture.');
  const data = new Uint8Array(await blob.arrayBuffer());
  return { data, type: 'jpg', width: coverWidth, height: coverHeight };
}

/**
 * Draws the cover.
 *
 * @param cover - the title, the author and the cover's design from the story page
 * @returns the cover, 1200 by 1800 pixels
 * @throws Error when the browser can't draw or the flag doesn't load
 */
export async function drawClassicCover(cover: ClassicCover): Promise<BookCoverPicture> {
  const canvas = document.createElement('canvas');
  canvas.width = coverWidth;
  canvas.height = coverHeight;
  const context = canvas.getContext('2d');
  if (context === null) throw new Error('This browser cannot draw the cover.');
  // Step 1: the fonts, with these words' letters: a canvas doesn't wait for them by itself. If one
  // can't load, the browser's next font in the list draws the words, as on the site.
  await Promise.allSettled([
    document.fonts.load(fontAt(titleSize, 'title'), cover.title),
    document.fonts.load(fontAt(authorSize, 'author'), cover.author),
  ]);
  // Step 2: the colour, the pattern and the label.
  const choice = resolveCoverChoice(cover);
  context.fillStyle = coverPalette[choice.background];
  context.fillRect(0, 0, coverWidth, coverHeight);
  drawPattern(context, choice);
  drawLabel(context, cover);
  // Step 3: an official national anthem's flag.
  if (choice.flag !== undefined) await drawFlag(context, cover, choice.flag);
  return jpegOf(canvas);
}
