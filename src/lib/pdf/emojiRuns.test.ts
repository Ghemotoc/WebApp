/**
 * Emoji in PDF text get the emoji font and the words around them keep the text font (tester
 * feedback, 29 Nov 2026: emoji printed as empty boxes).
 */
import { describe, expect, it } from 'vitest';

import { EMOJI_FONT } from './emojiFontName';
import { withEmojiFont } from './emojiRuns';

describe('withEmojiFont', () => {
  it('leaves text without emoji as plain text', () => {
    expect(withEmojiFont('Plouă încet © 2026')).toBe('Plouă încet © 2026');
  });

  it('puts each emoji in the emoji font and keeps the words around it', () => {
    expect(withEmojiFont('Luna \u{1F319} și \u{2B50}\u{FE0F}.')).toEqual([
      { text: 'Luna ' },
      { text: '\u{1F319}', font: EMOJI_FONT },
      { text: ' și ' },
      { text: '\u{2B50}\u{FE0F}', font: EMOJI_FONT },
      { text: '.' },
    ]);
  });

  it('keeps a joined emoji, a skin tone and a flag whole', () => {
    const family = '\u{1F468}\u{200D}\u{1F469}\u{200D}\u{1F467}';
    const wave = '\u{1F44B}\u{1F3FD}';
    const flag = '\u{1F1F7}\u{1F1F4}';
    expect(withEmojiFont(`${family}${wave}${flag}`)).toEqual([
      { text: family, font: EMOJI_FONT },
      { text: wave, font: EMOJI_FONT },
      { text: flag, font: EMOJI_FONT },
    ]);
  });
});
