/**
 * Tests for the cards' fit system (fit.ts; P07 "How the words fit" and P08 "The longest words",
 * canvas Version 96, Robert, 12 Dec 2026): widths come from the fonts' own letter widths, a title
 * steps down on one line to 72 px, then takes two balanced lines, then three cut lines; a word with
 * no spaces stays on one line to 56 px; the home headline takes one sentence a line; quotes keep 40
 * letters; the writer line never drops; the quiet line and the facts give way in the board's order.
 */
import { describe, expect, it } from 'vitest';

import {
  balancedTwoLines,
  cutQuote,
  fitFacts,
  fitOtherLine,
  fitQuietLine,
  fitQuote,
  fitPageTitle,
  fitTitle,
  wrapWords,
  fitTitleInLines,
  fitWriter,
  QUOTE_MOST_LETTERS,
  textWidth,
  titleStyle,
} from './fit.ts';

/** A story card's words column plus the cat's column a title may run over (522 + 170). */
const TITLE_ROOM = 692;
/** A story card's words column, clear of the cat. */
const COLUMN = 522;

describe('a line in French', () => {
  it('never starts with a question mark, and never ends with an opening quotation mark', () => {
    const style = { font: 'literata-600', fontSize: 42 } as const;
    for (const text of ['Quelle longueur pour un chapitre\u00A0?', 'Demande «\u00A0et si\u00A0», puis «\u00A0à qui\u00A0»']) {
      for (const width of [150, 250, 336, 420]) {
        const lines = wrapWords(text, style, width);
        expect(lines.some((line) => /^[?»]|«$/u.test(line)), lines.join(' / ')).toBe(false);
      }
    }
  });
});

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

describe('titles (Version 96, rules 1 to 3)', () => {
  it('keeps a short title on one line at the start size', () => {
    expect(fitTitle('The Lamp', TITLE_ROOM)).toEqual({ lines: ['The Lamp'], fontSize: 108, lineHeight: 113 });
  });

  it('steps a longer title down 8 px at a time, on one line, not below 72 px', () => {
    const fitted = fitTitle('The Salt Mine', TITLE_ROOM);
    expect(fitted.lines).toHaveLength(1);
    expect((108 - fitted.fontSize) % 8).toBe(0);
    expect(fitted.fontSize).toBeGreaterThanOrEqual(72);
    const line = fitted.lines[0] ?? '';
    expect(textWidth(line, 'literata-600', fitted.fontSize, -0.02 * fitted.fontSize)).toBeLessThanOrEqual(TITLE_ROOM);
  });

  it('starts a writer’s name at 124 px and a sentence at 96 px', () => {
    expect(fitTitle('inkwolf', TITLE_ROOM, 'large').fontSize).toBe(124);
    expect(fitTitle('Which town?', TITLE_ROOM, 'sentence').fontSize).toBe(96);
  });

  it('balances a title too long for one line at 72 px over two lines at 84, 76 or 68', () => {
    const title = 'Winter at the Lantern House';
    const fitted = fitTitle(title, TITLE_ROOM);
    expect(fitted.lines).toHaveLength(2);
    expect([84, 76, 68]).toContain(fitted.fontSize);
    expect(fitted.lines.join(' ')).toBe(title);
    expect((fitted.lines[1] ?? '').split(' ').length).toBeGreaterThan(1);
  });

  it('cuts the longest title (P08, 196 letters) to three lines at 64 px with "…"', () => {
    const title = 'The Very Long and Winding Account of Everything That Happened to the Lighthouse Keeper’s Daughter in the Winter the Ships Stopped Coming and the Sea Froze Over All the Way to the Islands Far Away';
    const fitted = fitTitle(title, TITLE_ROOM);
    expect(fitted.fontSize).toBe(64);
    expect(fitted.lines).toHaveLength(3);
    expect(fitted.lines[2]).toMatch(/…$/);
  });

  it('makes a page’s title smaller before it cuts a word (S1-E18-41)', () => {
    const title = 'Den eigenen Text überarbeiten, von der Handlung bis zum Komma';
    expect(fitTitle(title, 726).lines.join(' ')).toContain('…');
    const whole = fitPageTitle(title, 726);
    expect(whole.lines.join(' ')).toBe(title);
    expect(whole.lines.length).toBeLessThanOrEqual(3);
    expect(whole.fontSize).toBeLessThan(64);
  });

  it('keeps fewer lines when the card’s height asks for them', () => {
    const title = 'A '.repeat(80) + 'very long ending';
    expect(fitTitle(title, TITLE_ROOM, 'normal', 2).lines).toHaveLength(2);
    const one = fitTitle(title, TITLE_ROOM, 'normal', 1);
    expect(one).toMatchObject({ fontSize: 72 });
    expect(one.lines).toHaveLength(1);
  });

  it('keeps a word with no spaces on one line down to 56 px, then cuts it with "…"', () => {
    const shrunk = fitTitle('lanternhousewriter', TITLE_ROOM, 'large');
    expect(shrunk.lines).toEqual(['lanternhousewriter']);
    expect(shrunk.fontSize).toBeGreaterThanOrEqual(56);
    const cut = fitTitle('averyveryveryverylongusernamethatneverends', TITLE_ROOM, 'large');
    expect(cut.fontSize).toBe(56);
    expect(cut.lines).toHaveLength(1);
    expect(cut.lines[0]).toMatch(/…$/);
  });
});

describe('titles the page already breaks (the home headline)', () => {
  it('puts each sentence on its own line, even when the page’s lines would fit (Robert, 12 Dec 2026)', () => {
    const fitted = fitTitleInLines(['Read more. Write more.', 'Talk about it.'], 1000, 'sentence');
    expect(fitted.lines).toEqual(['Read more.', 'Write more.', 'Talk about it.']);
    expect(fitted.fontSize).toBe(96);
  });

  it('makes the words smaller rather than break a sentence (S1-E18-41)', () => {
    const fitted = fitTitleInLines(['Leia mais. Escreva mais.', 'Converse sobre isso.'], 620, 'sentence');
    expect(fitted.lines).toEqual(['Leia mais.', 'Escreva mais.', 'Converse sobre isso.']);
  });

  it('puts a one-sentence title on one line', () => {
    expect(fitTitleInLines(['Read and write'], TITLE_ROOM, 'sentence').lines).toEqual(['Read and write']);
  });
});

describe('quotes (Version 96, rule 6)', () => {
  it('breaks at the colon nearest the middle', () => {
    const fitted = fitQuote('Marley was dead: to begin with.', 1056 + 170 - 120);
    expect(fitted.lines).toEqual(['Marley was dead:', 'to begin with.']);
    expect(fitted.lineHeight).toBe(Math.round(fitted.fontSize * 1.1));
  });

  it('keeps at most 40 letters, cut at a sentence end past the 20th letter', () => {
    expect(cutQuote('It is a truth universally acknowledged. That a single man')).toBe('It is a truth universally acknowledged.');
    // A sentence end before the 20th letter is too early to cut at, so the cut falls at a word.
    expect(cutQuote('Call me Ishmael. Some years ago, never mind how long')).toBe('Call me Ishmael. Some years ago, never…');
    const cut = cutQuote('It was the best of times, it was the worst of times, it was the age of wisdom');
    expect([...cut].length).toBeLessThanOrEqual(QUOTE_MOST_LETTERS);
    expect(cut).toMatch(/[^,\s]…$/);
  });

  it('never takes more than three lines', () => {
    expect(fitQuote('It was the best of times, it was the worst of times.', 600).lines.length).toBeLessThanOrEqual(3);
  });
});

describe('the writer line (Version 96, rule 4)', () => {
  it('stays on one line at 42 px when it fits', () => {
    expect(fitWriter('by @inkwolf', '@inkwolf', COLUMN)).toEqual({ lines: ['by @inkwolf'], fontSize: 42, lineHeight: 52 });
  });

  it('cuts a 30-letter username with "…" on one line', () => {
    const name = '@' + 'w'.repeat(30);
    const fitted = fitWriter(`by ${name}`, name, COLUMN);
    expect(fitted.fontSize).toBe(30);
    expect(fitted.lines).toHaveLength(1);
    expect(fitted.lines[0]).toMatch(/^by @w+…$/);
  });

  it('wraps a 50-letter pen name to two lines at 30 px', () => {
    const name = 'Wilhelmina Bartholomew-Featherstonehaugh Quintero';
    const fitted = fitWriter(`by ${name}`, name, COLUMN);
    expect(fitted.fontSize).toBe(30);
    expect(fitted.lines).toHaveLength(2);
  });
});

describe('other lines, the quiet line and the facts', () => {
  it('takes at most two lines and ends with "…" when cut', () => {
    const blurb = 'A girl who keeps the last lantern on the coast hears a ship, that is not there at all, every single night of the winter';
    const fitted = fitOtherLine(blurb, 'inter-400', COLUMN);
    expect(fitted.fontSize).toBe(36);
    expect(fitted.lines).toHaveLength(2);
    expect(fitted.lines[1]).toMatch(/…$/);
    for (const line of fitted.lines) expect(textWidth(line, 'inter-400', 36)).toBeLessThanOrEqual(COLUMN);
  });

  it('keeps the quiet line on one line: whole at 36 px, a little smaller, then cut', () => {
    expect(fitQuietLine('Fiction · Classic', COLUMN)).toMatchObject({ lines: ['Fiction · Classic'], fontSize: 36 });
    expect(fitQuietLine('Magical realism and folklore tales', COLUMN).fontSize).toBeLessThan(36);
    const cut = fitQuietLine('The very long circle of fantasy writers who meet on Thursdays', COLUMN);
    expect(cut.lines).toHaveLength(1);
    expect(cut.lines[0]).toMatch(/…$/);
  });

  it('drops facts last-first, and drops a lone fact cut under 12 letters', () => {
    const style = { font: 'inter-600' as const, fontSize: 36 };
    expect(fitFacts('12 chapters · 41k reads · 9 min', style, 260)).toBe('12 chapters');
    expect(fitFacts('Thirty-two thousand words', style, 120)).toBe('');
  });

  it('finds no balanced split when even the halves are too wide', () => {
    expect(balancedTwoLines('Supercalifragilistic expialidocious', titleStyle(84), 200)).toBeNull();
  });
});
