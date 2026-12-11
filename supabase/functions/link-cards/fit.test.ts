/**
 * Tests for the cards' sizing system (fit.ts; board P07 "When the words are longer", canvas
 * Version 50): widths come from the fonts' own letter widths, titles sit on one line wherever they
 * can, quotes break at the mark nearest their middle, and nothing is cut without "…".
 */
import { describe, expect, it } from 'vitest';

import {
  balancedTwoLines,
  clampLines,
  fitLine,
  fitQuote,
  fitTitle,
  fitTitleInLines,
  LINE_STYLE,
  textWidth,
  titleStyle,
} from './fit.ts';

/** A story card's words column plus the cat's column a title may run over (522 + 170). */
const TITLE_ROOM = 692;

describe('measuring words with the card fonts', () => {
  it('measures wide letters wider than narrow ones', () => {
    expect(textWidth('MMMM', 'inter-600', 28)).toBeGreaterThan(textWidth('iiii', 'inter-600', 28));
  });

  it('grows with the size and the letter spacing', () => {
    const plain = textWidth('Salt', 'literata-600', 60);
    expect(textWidth('Salt', 'literata-600', 84)).toBeCloseTo((plain * 84) / 60, 5);
    expect(textWidth('Salt', 'literata-600', 60, -1.2)).toBeLessThan(plain);
  });
});

describe('titles (one line wherever possible)', () => {
  it('keeps a short title on one line at the start size', () => {
    expect(fitTitle('The Lamp Room', TITLE_ROOM)).toEqual({ lines: ['The Lamp Room'], fontSize: 84, lineHeight: 90 });
  });

  it('steps a longer title down until it fits one line', () => {
    const fitted = fitTitle('The Salt Mine Choir', TITLE_ROOM);
    expect(fitted.lines).toHaveLength(1);
    expect(fitted.fontSize).toBeLessThan(84);
    expect(textWidth(fitted.lines[0] ?? '', 'literata-600', fitted.fontSize, -0.02 * fitted.fontSize)).toBeLessThanOrEqual(
      TITLE_ROOM,
    );
  });

  it('starts a writer’s name at 100 px and a sentence at 72 px', () => {
    expect(fitTitle('inkwolf', TITLE_ROOM, 'large').fontSize).toBe(100);
    expect(fitTitle('Which town?', TITLE_ROOM, 'sentence').fontSize).toBe(72);
  });

  it('balances a title too long for one line at 60 px over two lines, never one word alone', () => {
    const title = 'The Lighthouse Keeper’s Daughter';
    const fitted = fitTitle(title, TITLE_ROOM);
    expect(fitted.fontSize).toBe(60);
    expect(fitted.lines).toHaveLength(2);
    expect(fitted.lines.join(' ')).toBe(title);
    expect((fitted.lines[1] ?? '').split(' ').length).toBeGreaterThan(1);
  });

  it('cuts a title past two lines at a word with "…"', () => {
    const title = 'A '.repeat(80) + 'very long ending';
    const fitted = fitTitle(title, TITLE_ROOM);
    expect(fitted.lines).toHaveLength(2);
    expect(fitted.lines[1]).toMatch(/…$/);
  });
});

describe('titles the page already breaks (the home headline, Version 57)', () => {
  it('keeps the page’s break when both lines fit: "Read more. Write more." / "Talk about it."', () => {
    const fitted = fitTitleInLines(['Read more. Write more.', 'Talk about it.'], 1000, 'sentence');
    expect(fitted.lines).toEqual(['Read more. Write more.', 'Talk about it.']);
  });

  it('puts each sentence on its own line when a page line is too wide, as the home hero does', () => {
    const fitted = fitTitleInLines(['Read more. Write more.', 'Talk about it.'], TITLE_ROOM, 'sentence');
    expect(fitted.lines).toEqual(['Read more.', 'Write more.', 'Talk about it.']);
  });

  it('puts a short title on one line', () => {
    expect(fitTitleInLines(['Read.', 'Write.'], TITLE_ROOM, 'sentence').lines).toEqual(['Read. Write.']);
  });

  it('falls back to balanced lines when a page line is too long for one', () => {
    const long = 'Read every story in every language and every genre we have';
    const fitted = fitTitleInLines([long, 'Talk.'], TITLE_ROOM, 'sentence');
    expect(fitted.lines.length).toBeLessThanOrEqual(2);
    expect(fitted.lines[0]).not.toBe(long);
  });
});

describe('quotes (a classic’s opening line)', () => {
  it('breaks at the colon nearest the middle', () => {
    // A classic's card: the whole inside, 1,056 px, as a quote may run over the cat's column.
    expect(fitQuote('Marley was dead: to begin with.', 1056)).toEqual({
      lines: ['Marley was dead:', 'to begin with.'],
      fontSize: 76,
      lineHeight: 84,
    });
  });

  it('never takes more than three lines', () => {
    const quote = 'It was the best of times, it was the worst of times, it was the age of wisdom, it was the age of foolishness, it was the epoch of belief.';
    const fitted = fitQuote(quote, 1056);
    expect(fitted.lines.length).toBeLessThanOrEqual(3);
  });
});

describe('the line under a title', () => {
  it('takes at most two lines and ends with "…" when cut', () => {
    const lines = fitLine('A girl who keeps the last lantern on the coast hears a ship, that is not there at all, every single night of the winter', 522);
    expect(lines).toHaveLength(2);
    expect(lines[1]).toMatch(/[^,\s]…$/);
  });

  it('keeps every line inside its width', () => {
    for (const line of clampLines('Stories that happen in Romanian towns, and the writers who set them there.', LINE_STYLE, 522, 2)) {
      expect(textWidth(line, 'inter-400', 36)).toBeLessThanOrEqual(522);
    }
  });

  it('finds no balanced split when even the halves are too wide', () => {
    expect(balancedTwoLines('Supercalifragilistic expialidocious', titleStyle(84), 200)).toBeNull();
  });
});
