/**
 * The emoji font's name in a PDF definition, on its own so the content builders can name the font
 * without pulling in the font file (emojiFont.ts, loaded only when a PDF is made).
 * Who calls it: emojiRuns.ts and emojiFont.ts.
 */
export const EMOJI_FONT = 'NotoEmoji';
