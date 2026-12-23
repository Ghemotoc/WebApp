/**
 * Draws the quote-share card on a canvas (story S1-E4-07; board 3.6 Share, "Your quote card").
 *
 * The card is drawn on the reader's device and never stored: the passage, the story's title,
 * "by <pen name>", the link and the product's name (S1-E4-07, first criterion). It is a square
 * 1080 px picture, the size most social apps take without cropping.
 * Backgrounds (S1-E4-07, fourth criterion; Robert, canvas comments, 16 Oct 2026): the default is
 * plain brand purple with no gold glow (the board's purple gradient), or one of our nine palette
 * colours. Light colours get dark words, dark ones light words, so the text keeps its contrast.
 * A writer may pick one palette colour for their story's new cards (IDEAS-1c, backgroundByKey).
 * A background may also be a picture: the story's uploaded cover or the reader's own checked
 * picture (GAPS-7; board: "Pictures are blurred automatically so the words stay easy to read").
 * It is drawn to fill the card, blurred, under a dark veil, and the words are white.
 * Who calls it: components/QuoteCardCanvas.tsx, and lib/pictureCard.ts for the shared footer
 * (S1-E4-11). What it calls: the canvas 2D API, and src/lib/verseLines.ts for a poem's lines
 * (S1-E5-20).
 */
import { isVerse, stanzasOf } from '@/lib/verseLines';

/** One background a card can have. */
export interface QuoteCardBackground {
  /** The key the picker and the translations use. */
  key: string;
  /** A flat colour, or the default purple's gradient stops. */
  colours: readonly string[];
  /** True for light colours, which take dark words. */
  isLight: boolean;
  /**
   * A picture drawn instead of the colours, blurred under a dark veil (GAPS-7). The colours stay
   * as what shows until the picture is drawn; isLight is false, because the veil is dark.
   */
  picture?: ImageBitmap;
}

/** The default: the board's brand purple (#2A0F36 to #7A3D96), no gold glow. */
export const purpleBackground: QuoteCardBackground = {
  key: 'purple',
  colours: ['#2A0F36', '#4D1B5E', '#7A3D96'],
  isLight: false,
};

/** "Or one of our colours": the board's nine swatches, in its order. */
export const paletteBackgrounds: readonly QuoteCardBackground[] = [
  { key: 'plum', colours: ['#481C5F'], isLight: false },
  { key: 'violet', colours: ['#672786'], isLight: false },
  { key: 'gold', colours: ['#E6C24C'], isLight: true },
  { key: 'ink', colours: ['#26142E'], isLight: false },
  { key: 'lilac', colours: ['#E9DDF0'], isLight: true },
  { key: 'blush', colours: ['#F6D3DC'], isLight: true },
  { key: 'sky', colours: ['#D7E6F2'], isLight: true },
  { key: 'sage', colours: ['#C9D8BF'], isLight: true },
  { key: 'paper', colours: ['#FAF8F5'], isLight: true },
];

/**
 * Finds a palette colour by its key, for the writer's card colour (IDEAS-1c).
 *
 * @param key - a palette key such as "sage", or null when the writer picked none
 * @returns the background, or null for no key or one that isn't on the palette
 */
export function backgroundByKey(key: string | null): QuoteCardBackground | null {
  if (key === null) return null;
  return paletteBackgrounds.find((background) => background.key === key) ?? null;
}

/** What goes on a card. */
export interface QuoteCardContent {
  passage: string;
  storyTitle: string;
  /** "by inkwolf", already in the reader's language. */
  writerLine: string;
  /** The chapter's link without "https://" (lib/shareLink.ts). */
  link: string;
  productName: string;
  background: QuoteCardBackground;
}

/** Measures a line of text in the font currently set. */
export type MeasureText = (text: string) => number;

/** The card's size and margins, in canvas pixels. */
export const cardSize = 1080;
export const margin = 96;
const textWidth = cardSize - margin * 2;

/** The fonts the card uses: the reading serif for the quote, the app's own for the rest. */
const quoteFontFamily = 'Georgia, "Times New Roman", serif';
const titleFontFamily = '"Funnel Display Variable", "Funnel Display", Inter, sans-serif';
const bodyFontFamily = 'Inter, system-ui, sans-serif';

/**
 * Breaks text into lines no wider than maxWidth, on spaces; a word wider than a line is cut.
 *
 * @param text - the text, single-spaced
 * @param maxWidth - the widest a line may be
 * @param measure - measures a line in the font in use
 * @returns the lines, in order
 */
export function wrapLines(text: string, maxWidth: number, measure: MeasureText): string[] {
  const lines: string[] = [];
  let line = '';
  for (const word of text.split(' ').filter((part) => part !== '')) {
    // Step 1: the word fits on the current line.
    const tried = line === '' ? word : `${line} ${word}`;
    if (measure(tried) <= maxWidth) {
      line = tried;
      continue;
    }
    // Step 2: it doesn't: close the line, then cut the word itself if it is too wide alone.
    if (line !== '') lines.push(line);
    line = '';
    for (const character of Array.from(word)) {
      if (line !== '' && measure(line + character) > maxWidth) {
        lines.push(line);
        line = '';
      }
      line += character;
    }
  }
  if (line !== '') lines.push(line);
  return lines;
}

/**
 * The quote's font size: shorter passages get bigger words.
 *
 * @param passage - the quote
 * @returns the size in canvas pixels
 */
export function quoteFontSize(passage: string): number {
  const length = Array.from(passage).length;
  if (length <= 80) return 64;
  if (length <= 160) return 52;
  return 44;
}

/** One drawn line of the passage and how far it is set in, in canvas pixels. */
export interface PassageLine {
  text: string;
  indent: number;
}

/** The room for the passage, from under the quote mark to above the footer. */
const passageTop = 280;
const passageBottom = 800;

/** A line's height next to its font size, and how far a poem's indents go, in the same measure. */
const lineHeightRatio = 1.4;
const indentStepRatio = 1.5;

/** The smallest words a card draws; only a poem of many short lines comes near it. */
const smallestQuoteSize = 16;

/**
 * Lays out a passage at one font size. Prose wraps on spaces. Each line of a poem starts on its own
 * line, a line too long for the card goes on under itself, set in, and an empty line stands between
 * two stanzas, as the reader draws them (S1-E5-20).
 *
 * @param passage - the quote
 * @param size - the font size, for the indents
 * @param measure - measures a line in the font in use
 * @returns the lines, in order
 */
export function layOutPassage(passage: string, size: number, measure: MeasureText): PassageLine[] {
  if (!isVerse(passage)) {
    return wrapLines(passage, textWidth, measure).map((text) => ({ text, indent: 0 }));
  }
  const hanging = Math.round(size * lineHeightRatio);
  return stanzasOf(passage).flatMap((stanza, stanzaIndex) => {
    const lines = stanza.flatMap((line) => {
      const indent = Math.round(line.indentSteps * size * indentStepRatio);
      // The room leaves space for the hanging part, so every piece of a wrapped line fits.
      const pieces = wrapLines(line.words, textWidth - indent - hanging, measure);
      return pieces.map((text, index) => ({
        text,
        indent: index === 0 ? indent : indent + hanging,
      }));
    });
    return stanzaIndex === 0 ? lines : [{ text: '', indent: 0 }, ...lines];
  });
}

/**
 * The passage at the largest size that fits its room: the size for its length, then smaller for a
 * poem of many lines (S1-E5-20).
 *
 * @param passage - the quote
 * @param measureAt - gives the measure for a font size
 * @returns the size and the lines at that size
 */
export function fitPassage(
  passage: string,
  measureAt: (size: number) => MeasureText,
): { size: number; lines: PassageLine[] } {
  let size = quoteFontSize(passage);
  let lines = layOutPassage(passage, size, measureAt(size));
  const isTooTall = () =>
    lines.length * Math.round(size * lineHeightRatio) > passageBottom - passageTop;
  while (isTooTall() && size > smallestQuoteSize) {
    size -= 4;
    lines = layOutPassage(passage, size, measureAt(size));
  }
  return { size, lines };
}

/** The colour a picture background falls back to and is veiled with: the palette's ink. */
export const pictureVeilColour = '#26142E';

/**
 * How dark the veil over a picture is. At 0.72 white words keep at least 4.5:1 even over a pure
 * white picture (the veiled white is #635669, 6.8:1 against white; WCAG 2.2, 1.4.3).
 */
export const pictureVeilStrength = 0.72;

/** The picture is shrunk to this many pixels a side and stretched back, which blurs it. */
const blurredSide = 54;

/**
 * Makes a picture background from a decoded picture.
 *
 * @param key - the picker's key: 'cover' or 'own'
 * @param picture - the decoded picture
 * @returns the background, with white words
 */
export function pictureBackground(key: string, picture: ImageBitmap): QuoteCardBackground {
  return { key, colours: [pictureVeilColour], isLight: false, picture };
}

/**
 * The part of a picture that fills a square without stretching: the middle, cut to a square.
 *
 * @param width - the picture's width
 * @param height - its height
 * @returns the square to copy from the picture
 */
export function squareCrop(width: number, height: number) {
  const side = Math.min(width, height);
  return { x: (width - side) / 2, y: (height - side) / 2, side };
}

/**
 * Fills the card with a picture: cut to a square, blurred and veiled, so the words on top stay
 * easy to read whatever the picture shows. The blur is made by shrinking the picture and
 * stretching it back, which every browser does the same way (a canvas blur filter isn't
 * available everywhere).
 *
 * @param context - the canvas's 2D context
 * @param picture - the decoded picture
 */
function paintPicture(context: CanvasRenderingContext2D, picture: ImageBitmap) {
  const crop = squareCrop(picture.width, picture.height);
  // Step 1: the picture, very small, on a canvas of its own.
  const small = document.createElement('canvas');
  small.width = blurredSide;
  small.height = blurredSide;
  const smallContext = small.getContext('2d');
  // Step 2: stretched back over the whole card, smoothed. Without a second canvas (which only a
  // broken browser lacks) the picture is drawn sharp; the veil still keeps the words readable.
  context.imageSmoothingEnabled = true;
  context.imageSmoothingQuality = 'high';
  if (smallContext === null) {
    context.drawImage(picture, crop.x, crop.y, crop.side, crop.side, 0, 0, cardSize, cardSize);
  } else {
    smallContext.imageSmoothingQuality = 'high';
    smallContext.drawImage(
      picture,
      crop.x,
      crop.y,
      crop.side,
      crop.side,
      0,
      0,
      blurredSide,
      blurredSide,
    );
    context.drawImage(small, 0, 0, cardSize, cardSize);
  }
  // Step 3: the dark veil.
  context.globalAlpha = pictureVeilStrength;
  context.fillStyle = pictureVeilColour;
  context.fillRect(0, 0, cardSize, cardSize);
  context.globalAlpha = 1;
}

/**
 * Fills the card with its background.
 *
 * @param context - the canvas's 2D context
 * @param background - the chosen background
 */
export function paintBackground(
  context: CanvasRenderingContext2D,
  background: QuoteCardBackground,
) {
  if (background.picture !== undefined) {
    paintPicture(context, background.picture);
    return;
  }
  if (background.colours.length === 1) {
    context.fillStyle = background.colours[0] ?? '#481C5F';
  } else {
    // The board's 160° gradient, from the top left corner to the bottom right.
    const gradient = context.createLinearGradient(0, 0, cardSize * 0.35, cardSize);
    background.colours.forEach((colour, index) => {
      gradient.addColorStop(index / (background.colours.length - 1), colour);
    });
    context.fillStyle = gradient;
  }
  context.fillRect(0, 0, cardSize, cardSize);
}

/** The colours of the words on a background. */
export function inkFor(background: QuoteCardBackground) {
  if (background.isLight) return { text: '#2A0E33', soft: '#4A3A52', mark: '#672786' };
  return { text: '#FFFFFF', soft: '#E9DDF0', mark: '#E6C24C' };
}

/**
 * Draws the quote mark and the passage, centred in the space above the footer.
 *
 * @param context - the canvas's 2D context
 * @param passage - the quote
 * @param colours - the words' colours
 */
function drawPassage(
  context: CanvasRenderingContext2D,
  passage: string,
  colours: ReturnType<typeof inkFor>,
) {
  // Step 1: the big opening quote mark in the top corner.
  context.fillStyle = colours.mark;
  context.font = `bold 180px ${quoteFontFamily}`;
  context.fillText('”', margin - 8, margin + 130);
  // Step 2: the passage, wrapped and centred between the mark and the footer.
  // The measure sets the font first, so the last size tried is also the font drawn below.
  const { size, lines } = fitPassage(passage, (triedSize) => {
    context.font = `${triedSize}px ${quoteFontFamily}`;
    return (text) => context.measureText(text).width;
  });
  const lineHeight = Math.round(size * lineHeightRatio);
  let y = passageTop + (passageBottom - passageTop - lines.length * lineHeight) / 2 + size;
  context.fillStyle = colours.text;
  for (const line of lines) {
    context.fillText(line.text, margin + line.indent, y);
    y += lineHeight;
  }
}

/**
 * The largest size, from a list of sizes, at which a text fits in the given number of lines.
 *
 * @param context - the canvas's 2D context (its font is changed)
 * @param text - the text
 * @param fit - fontFor (the font for a size), sizes (to try, largest first) and maxLines
 * @returns the size and the lines at that size (the smallest size if none fits)
 */
function fitText(
  context: CanvasRenderingContext2D,
  text: string,
  fit: { fontFor: (size: number) => string; sizes: readonly number[]; maxLines: number },
): { size: number; lines: string[] } {
  let fitted = { size: fit.sizes[fit.sizes.length - 1] ?? 24, lines: [text] };
  for (const size of fit.sizes) {
    context.font = fit.fontFor(size);
    const lines = wrapLines(text, footerWidth, (line) => context.measureText(line).width);
    fitted = { size, lines };
    if (lines.length <= fit.maxLines) break;
  }
  return fitted;
}

/** The footer's width: the whole text width (the product's name sits at the top). */
const footerWidth = textWidth;

/**
 * Draws the footer from the bottom up: the link, "by <pen name>" and the story's title, each
 * shrunk until it fits, so the full title and the full link always show.
 *
 * @param context - the canvas's 2D context
 * @param content - the card's content
 * @param colours - the words' colours
 */
export function drawFooter(
  context: CanvasRenderingContext2D,
  content: Pick<QuoteCardContent, 'storyTitle' | 'writerLine' | 'link'>,
  colours: ReturnType<typeof inkFor>,
) {
  // Step 1: the link on the last line, as small as 18 px to fit in one line.
  context.fillStyle = colours.soft;
  const link = fitText(context, content.link, {
    fontFor: (size) => `${size}px ${bodyFontFamily}`,
    sizes: [26, 22, 18],
    maxLines: 1,
  });
  link.lines.forEach((line, index) => context.fillText(line, margin, 1000 + index * 24));
  // Step 2: "by <pen name>" above it.
  context.font = `28px ${bodyFontFamily}`;
  context.fillText(content.writerLine, margin, 956);
  // Step 3: the title above that, up to two lines.
  context.fillStyle = colours.text;
  const title = fitText(context, content.storyTitle, {
    fontFor: (size) => `bold ${size}px ${titleFontFamily}`,
    sizes: [40, 34, 28],
    maxLines: 2,
  });
  const lineHeight = Math.round(title.size * 1.2);
  title.lines.forEach((line, index) => {
    context.fillText(line, margin, 908 - (title.lines.length - 1 - index) * lineHeight);
  });
}

/**
 * Draws the product's name in the top right corner, where the board has the logo.
 *
 * @param context - the canvas's 2D context
 * @param productName - from the brand config
 * @param colours - the words' colours
 */
export function drawProductName(
  context: CanvasRenderingContext2D,
  productName: string,
  colours: ReturnType<typeof inkFor>,
) {
  context.fillStyle = colours.mark;
  context.font = `bold 32px ${titleFontFamily}`;
  context.textAlign = 'right';
  context.fillText(productName, cardSize - margin, margin + 32);
  context.textAlign = 'left';
}

/**
 * Draws a whole card.
 *
 * @param context - a 1080 × 1080 canvas's 2D context
 * @param content - what goes on the card
 */
export function drawQuoteCard(context: CanvasRenderingContext2D, content: QuoteCardContent): void {
  const colours = inkFor(content.background);
  paintBackground(context, content.background);
  context.textBaseline = 'alphabetic';
  context.textAlign = 'left';
  drawPassage(context, content.passage, colours);
  drawFooter(context, content, colours);
  drawProductName(context, content.productName, colours);
}
