/**
 * Tests for script-font-faces.ts: the Noto story fonts lose only the faces Literata already draws
 * (FONTS-SCRIPTS).
 */
import { describe, expect, it } from 'vitest';

import { isRedundantStoryFace } from './script-font-faces';

describe('isRedundantStoryFace', () => {
  it('drops a Noto story font’s Latin, Cyrillic, Greek and Vietnamese copies', () => {
    expect(
      isRedundantStoryFace(
        'Noto Serif TC Variable',
        'url(/assets/noto-serif-tc-latin-wght-normal-x.woff2)',
      ),
    ).toBe(true);
    expect(
      isRedundantStoryFace(
        "'Noto Naskh Arabic Variable'",
        'url(./files/noto-naskh-arabic-latin-ext-wght-normal.woff2)',
      ),
    ).toBe(true);
    expect(
      isRedundantStoryFace(
        'Noto Serif Myanmar',
        'url(/a/noto-serif-myanmar-cyrillic-400-normal.woff2)',
      ),
    ).toBe(true);
    expect(
      isRedundantStoryFace(
        'Noto Serif Thai Variable',
        'url(/a/noto-serif-thai-vietnamese-wght-normal.woff2)',
      ),
    ).toBe(true);
  });

  it('keeps each font’s own script and every Literata face', () => {
    expect(
      isRedundantStoryFace(
        'Noto Serif TC Variable',
        'url(/assets/noto-serif-tc-95-wght-normal.woff2)',
      ),
    ).toBe(false);
    expect(
      isRedundantStoryFace(
        'Noto Serif Thai Variable',
        'url(/a/noto-serif-thai-thai-wght-normal.woff2)',
      ),
    ).toBe(false);
    expect(
      isRedundantStoryFace('Literata Variable', 'url(/a/literata-latin-wght-normal.woff2)'),
    ).toBe(false);
  });
});
