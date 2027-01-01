/**
 * Tests the space inside the swiping links of Contents (S1-E21-11): on every phone and in every
 * language one link is cut at the edge, so a reader sees that the line goes on.
 *
 * Who runs it: `npm test`. What it calls: linkSideSpace.
 */
import { describe, expect, it } from 'vitest';

import { linkSideSpace } from './linkSideSpace';

/** The five links as a browser drew them, in px, with 16 px at each side (measured 1 January 2027). */
const measuredLinks: Record<string, number[]> = {
  en: [127.5, 165.9, 127.3, 130.6, 111.8],
  ro: [120.7, 147.3, 174.2, 153, 126.8],
  sv: [124.4, 148.3, 114.4, 171.9, 111.1],
  nb: [124.4, 143.3, 113.7, 186.8, 111.1],
  da: [124.4, 179.1, 111.8, 191.1, 111.1],
  de: [105.7, 164, 137.4, 185.2, 120.1],
  fr: [140.5, 176.5, 182.4, 182.7, 134.8],
  es: [127.8, 180.6, 172.9, 185.4, 126.6],
  it: [129.3, 191.6, 180.1, 174.1, 157.6],
  pt: [140.5, 169.3, 181, 171.1, 154.6],
};

/** True when a link starts on the screen and ends outside it. */
function hasACutLink(contentWidths: number[], lineWidth: number): boolean {
  const space = linkSideSpace(contentWidths, lineWidth);
  let start = 16;
  return contentWidths.some((width) => {
    const end = start + width + 2 * space;
    const isCut = start < lineWidth - 16 && end > lineWidth;
    start = end + 8;
    return isCut;
  });
}

describe('the swiping links in Contents', () => {
  it.each(Object.entries(measuredLinks))(
    'always leave one link cut at the edge of a phone in %s',
    (_language, widths) => {
      const contentWidths = widths.map((width) => width - 32);
      const phones = Array.from({ length: 280 }, (_, index) => 320 + index);
      expect(phones.filter((phone) => !hasACutLink(contentWidths, phone))).toEqual([]);
    },
  );

  it('keep the usual space when every link fits', () => {
    expect(linkSideSpace([90, 90], 390)).toBe(16);
  });

  it('keep the usual space when no space would cut a link', () => {
    expect(linkSideSpace([], 0)).toBe(16);
  });
});
