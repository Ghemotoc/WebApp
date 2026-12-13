/**
 * Tests for the words above a card's button (top-fit.ts; P07 "How the words fit" and P08 "The
 * longest words", canvas Version 96, Robert, 12 Dec 2026): every part takes its own fit, and when
 * the parts are taller than the card allows, they give way in the board's order, the writer line
 * never.
 */
import { describe, expect, it } from 'vitest';

import type { CardChild } from './cards.ts';
import { fittedTop, type TopPart } from './top-fit.ts';

/** The texts of drawn parts, one list a part. */
function textsOfParts(nodes: CardChild[]): string[][] {
  const textsOf = (child: CardChild | CardChild[] | undefined): string[] => {
    if (child === undefined || child === null) return [];
    if (Array.isArray(child)) return child.flatMap((part) => textsOf(part));
    if (typeof child === 'string') return [child];
    return textsOf(child.props.children);
  };
  return nodes.map((node) => textsOf(node));
}

/** The 196-letter title of board P08. */
const LONGEST_TITLE =
  'The Very Long and Winding Account of Everything That Happened to the Lighthouse Keeper’s Daughter in the Winter the Ships Stopped Coming and the Sea Froze Over All the Way to the Islands Far Away';

describe('the words above the button', () => {
  it('keeps every part of a card with short words', () => {
    const parts: TopPart[] = [
      { kind: 'kicker', text: 'Mystery · Ongoing' },
      { kind: 'title', text: 'The Salt Mine Choir', colour: '#2a0e33' },
      { kind: 'writer', text: 'by @inkwolf', name: '@inkwolf' },
    ];
    expect(textsOfParts(fittedTop(parts, 522, true))).toEqual([
      ['Mystery · Ongoing'],
      ['The Salt', 'Mine Choir'],
      ['by @inkwolf'],
    ]);
  });

  it('fits the longest words of P08 and never drops the writer line', () => {
    const name = 'Wilhelmina Bartholomew-Featherstonehaugh Quintero';
    const parts: TopPart[] = [
      { kind: 'kicker', text: 'Chapter 12 of 48 · Ongoing' },
      { kind: 'title', text: LONGEST_TITLE, colour: '#2a0e33' },
      { kind: 'meta', text: LONGEST_TITLE },
      { kind: 'writer', text: `by ${name}`, name },
    ];
    const texts = textsOfParts(fittedTop(parts, 522, true));
    const writer = texts[texts.length - 1] ?? [];
    expect(writer.join(' ')).toMatch(/^by Wilhelmina/);
    // The title keeps three lines at most and the story's line one, each cut with "…".
    const title = texts.find((lines) => lines[0]?.startsWith('The Very Long')) ?? [];
    expect(title.length).toBeLessThanOrEqual(3);
    expect(title[title.length - 1]).toMatch(/…$/);
  });

  it('drops the line under the title before the kicker, and the kicker before the title', () => {
    const parts: TopPart[] = [
      { kind: 'kicker', text: 'Help' },
      { kind: 'title', text: LONGEST_TITLE, colour: '#2a0e33' },
      { kind: 'line', text: LONGEST_TITLE, colour: '#33283a' },
      { kind: 'meta', text: LONGEST_TITLE },
      { kind: 'writer', text: 'by @inkwolf', name: '@inkwolf' },
    ];
    const texts = textsOfParts(fittedTop(parts, 522, true)).map((lines) => lines.join(' '));
    expect(texts[0]).toBe('Help');
    expect(texts.some((text) => text.startsWith('The Very Long'))).toBe(true);
    expect(texts[texts.length - 1]).toBe('by @inkwolf');
  });
});
