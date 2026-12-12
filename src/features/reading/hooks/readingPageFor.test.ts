/**
 * Tests for readingPageFor in hooks/useReadingLook.ts: the classes each reader paper gives the
 * reading area and the chapter's column (V82, Robert, 12 Dec 2026; board note B04-ReaderSettings).
 */
import { describe, expect, it } from 'vitest';

import { readingPageFor } from './useReadingLook';

describe('readingPageFor', () => {
  it('gives the whole reading area the chosen paper, so it colours the row under the bars', () => {
    expect(readingPageFor('sepia').areaClassName).toBe('tmc-reading-area tmc-reading-area--sepia');
    expect(readingPageFor('grey').areaClassName).toBe('tmc-reading-area tmc-reading-area--grey');
    expect(readingPageFor('white').areaClassName).toBe('tmc-reading-area tmc-reading-area--white');
  });

  it('brings the night tokens to the area on Black paper, for the dark paper and light text', () => {
    const black = readingPageFor('black');
    expect(black.areaClassName).toBe('tmc-reading-area tmc-reading-area--black');
    expect(black.dataTheme).toBe('night');
    expect(readingPageFor('sepia').dataTheme).toBeUndefined();
  });

  it('keeps the chapter column and the settings preview on the same paper class', () => {
    expect(readingPageFor('grey').className).toBe('tmc-reading-page tmc-reading-page--grey');
    expect(readingPageFor('black').className).toBe('tmc-reading-page tmc-reading-page--paper');
  });
});
