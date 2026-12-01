/**
 * Gives every emoji in a piece of PDF text the emoji font, so it prints as itself rather than as
 * an empty box (tester feedback, 29 Nov 2026). The words around it keep the text font.
 * Who calls it: textRun() in inlineToPdf.ts and the titles in storyToPdf.ts. What it calls:
 * nothing; it builds plain pdfmake runs. The font itself is registered by loadPdfMake().
 */
import type { ContentText } from 'pdfmake/interfaces';

import { EMOJI_FONT } from './emojiFontName';

/**
 * One emoji as people type it: a picture character with its optional variation selector and skin
 * tone, joined by zero-width joiners into one emoji (a family, a profession), or a flag (two
 * regional letters). The keycaps (1\uFE0F⃣) and plain symbols such as © stay in the text font.
 */
const EMOJI =
  /(?:\p{Regional_Indicator}{2}|\p{Extended_Pictographic}\uFE0F?\p{Emoji_Modifier}?(?:\u200D\p{Extended_Pictographic}\uFE0F?\p{Emoji_Modifier}?)*)/gu;

/** Characters that are picture characters but that Roboto already draws well. */
const TEXT_FONT_SYMBOLS = new Set(['©', '®', '™']);

/**
 * Splits text into its words and its emoji, the emoji in the emoji font.
 *
 * @param text - the text of one run
 * @returns the text unchanged when it holds no emoji, otherwise the pieces in order
 */
export function withEmojiFont(text: string): string | ContentText[] {
  // Step 1: no emoji (the usual case): nothing to do, so the run stays a plain string.
  const matches = Array.from(text.matchAll(EMOJI)).filter(
    (match) => !TEXT_FONT_SYMBOLS.has(match[0]),
  );
  if (matches.length === 0) return text;
  // Step 2: the words between the emoji as they are, each emoji in the emoji font.
  const pieces: ContentText[] = [];
  let position = 0;
  for (const match of matches) {
    const start = match.index;
    if (start > position) pieces.push({ text: text.slice(position, start) });
    pieces.push({ text: match[0], font: EMOJI_FONT });
    position = start + match[0].length;
  }
  if (position < text.length) pieces.push({ text: text.slice(position) });
  return pieces;
}
