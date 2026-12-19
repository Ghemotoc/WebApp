/**
 * Tests for scriptFonts.ts: which languages need the Chinese, Japanese and Korean story fonts
 * (FONTS-SCRIPTS).
 */
import { describe, expect, it } from 'vitest';

import { needsCjkFonts } from './scriptFonts';

describe('needsCjkFonts', () => {
  it('Chinese, Classical Chinese, Cantonese, Japanese and Korean need them', () => {
    for (const tag of ['zh', 'zh-Hant', 'zh-TW', 'lzh', 'yue', 'ja', 'ko', 'jpn', 'kor']) {
      expect(needsCjkFonts(tag)).toBe(true);
    }
  });

  it('a named Han, kana or Hangul script needs them whatever the language', () => {
    expect(needsCjkFonts('vi-Hani')).toBe(true);
    expect(needsCjkFonts('ain-Kana')).toBe(true);
  });

  it('Romanian, English, Hindi, Korean in Latin letters and an unknown language do not', () => {
    for (const tag of ['ro', 'en', 'hi', 'ko-Latn', '', null, undefined]) {
      expect(needsCjkFonts(tag)).toBe(false);
    }
  });
});
