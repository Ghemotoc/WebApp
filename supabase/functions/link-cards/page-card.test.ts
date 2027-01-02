/**
 * Tests for the link picture of a page (S1-E18-65; Sasha's math, 2 January 2027): the colors can be read,
 * every title stands whole and every picture of the ten languages keeps its words inside their room. The
 * drawing library only runs in the Edge Function and the script, so these read the plain trees.
 */
import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';

import { wantedPictures } from '../../../scripts/link-cards/page-pictures.ts';
import { fontsHold } from './drawable-signs.ts';
import type { CardBrand, CardChild, CardNode } from './cards.ts';
import { pageCardTree, type PageCard } from './page-card.ts';
import { fitPage, narrowColumn, titleLineWidth, wideColumn, type TitleLine } from './page-fit.ts';
import { guideLook, guideLooks, heroColours, heroLook, otherGuideLook, type PageLook } from './page-look.ts';
import { pieceTexts, type PagePiece } from './page-pieces.ts';

const brand: CardBrand = { name: 'Example', mark: 'data:image/svg+xml;base64,AC==', markOnDark: 'data:image/svg+xml;base64,AD==' };
const pictures = wantedPictures();

/** How light a color is (WCAG 2.2, relative luminance). */
function lightnessOf(hex: string): number {
  const [red = 0, green = 0, blue = 0] = [1, 3, 5]
    .map((start) => parseInt(hex.slice(start, start + 2), 16) / 255)
    .map((part) => (part <= 0.04045 ? part / 12.92 : ((part + 0.055) / 1.055) ** 2.4));
  return 0.2126 * red + 0.7152 * green + 0.0722 * blue;
}

/** The contrast of two colors (WCAG 2.2, 1.4.3). */
function contrastOf(one: string, other: string): number {
  const [darker = 0, lighter = 0] = [lightnessOf(one), lightnessOf(other)].sort((a, b) => a - b);
  return (lighter + 0.05) / (darker + 0.05);
}

/** Every text of a tree, in order. */
function textsOf(child: CardChild | CardChild[] | undefined): string[] {
  if (child === undefined) return [];
  if (Array.isArray(child)) return child.flatMap(textsOf);
  return typeof child === 'string' ? [child] : textsOf(child.props.children);
}

/** A page with a title, and the rest as plain as it can be. */
function cardWith(changes: Partial<PageCard>): PageCard {
  return { look: heroLook('sky'), title: ['Together'], titleAccent: '', line: '', button: 'Join', piece: null, ...changes };
}

/** The words of a title as the drawing splits them. */
const lineOf = (text: string): TitleLine => text.split(' ').map((word) => ({ text: word, isAccent: false }));

describe('the colors of a page’s picture', () => {
  const looks: [string, PageLook][] = [
    ...Object.keys(heroColours).map((tint): [string, PageLook] => [tint, heroLook(tint)]),
    ...Object.entries(guideLooks),
    ['other guides', otherGuideLook],
  ];

  it.each(looks)('can be read on %s: the words, and the button and the cat', (_name, look) => {
    expect(contrastOf(look.words, look.background)).toBeGreaterThanOrEqual(4.5);
    // The button's words have the picture's color, so this pair counts for both.
    expect(contrastOf(look.accent, look.background)).toBeGreaterThanOrEqual(4.5);
  });

  it('are the colors of the heroes on the pages', () => {
    const tokens = readFileSync('src/styles/tokens.css', 'utf8');
    for (const [name, colour] of Object.entries(heroColours)) {
      const onThePage = new RegExp(`--card-${name}: (#[0-9a-f]{6});`, 'u').exec(tokens)?.[1];
      expect(onThePage?.toUpperCase(), name).toBe(colour);
    }
  });

  it('are lilac for a hero without a color, and ink for a guide’s area without one', () => {
    expect(heroLook(undefined).background).toBe(heroColours.lilac);
    expect(heroLook('constructor').background).toBe(heroColours.lilac);
    expect(guideLook('a-new-area')).toBe(otherGuideLook);
  });
});

describe('the title of a page’s picture', () => {
  it('stands whole, however long it is', () => {
    const long = 'How to write the first chapter of a long novel that people will want to finish, even when they only have ten minutes';
    const piece: PagePiece = { kind: 'guide', headings: ['Begin late', 'Ask a question'] };
    for (const card of [cardWith({ title: [long] }), cardWith({ title: [long], piece })]) {
      expect(textsOf(pageCardTree(card, brand)).join(' ')).toContain(long);
    }
  });

  it('gets smaller before one long word leaves its room', () => {
    const fitted = fitPage([lineOf('Donaudampfschifffahrtsgesellschaft')], '', narrowColumn);
    expect(titleLineWidth(fitted.titleLines[0] ?? [], fitted.titleSize)).toBeLessThanOrEqual(narrowColumn.width);
  });

  it('leaves room above the button when it takes three lines, and the home page’s own lines stay big', () => {
    const threeLines = fitPage([lineOf('Noms de famille pour personnages')], '', wideColumn);
    expect(threeLines.titleSize).toBe(wideColumn.sizes[1]);
    const home = fitPage([lineOf('Read more.'), lineOf('Write more.'), lineOf('Talk about it.')], '', wideColumn);
    expect(home.titleSize).toBe(wideColumn.sizes[0]);
  });

  it('leaves no word alone in the middle of three lines', () => {
    const { titleLines } = fitPage([lineOf('Where to post your writing online')], '', narrowColumn);
    expect(titleLines.slice(0, -1).every((line) => line.length > 1)).toBe(true);
  });

  it('has at most two rows of words under it beside a piece, and more without one', () => {
    const line = 'A page that asks a writer one question after the other until a whole story stands there, from the first idea on.';
    expect(fitPage([lineOf('Story ideas')], line, narrowColumn).lineRows).toEqual([]);
    expect(fitPage([lineOf('Story ideas')], line, wideColumn).lineRows.length).toBeGreaterThan(2);
  });

  it('breaks where the page breaks it, with the last part in raspberry italics', () => {
    const tree = pageCardTree(cardWith({ title: ['Read more.', 'Write more.'], titleAccent: 'Talk about it.' }), brand);
    const accent = nodesOf(tree).filter((node) => node.props.style?.fontStyle === 'italic');
    expect(accent.map((node) => node.props.children)).toEqual(['Talk', 'about', 'it.']);
  });

  it('loses the line under it when both don’t fit, and the line is never cut', () => {
    const line = `${'A very long sentence that goes on '.repeat(12)}to its end.`;
    const fitted = fitPage([lineOf('Writing prompts for stories')], line, narrowColumn);
    expect(fitted.lineRows).toEqual([]);
  });
});

/** Every box and picture of a tree. */
function nodesOf(child: CardChild | CardChild[] | undefined): CardNode[] {
  if (child === undefined || typeof child === 'string') return [];
  if (Array.isArray(child)) return child.flatMap(nodesOf);
  return [child, ...nodesOf(child.props.children)];
}

describe('the two steps of a guide', () => {
  it('get smaller when they are long, and the second one goes before it is cut', () => {
    const sizesOf = (headings: string[]) =>
      nodesOf(pageCardTree(cardWith({ piece: { kind: 'guide', headings } }), brand))
        .filter((node) => node.props.style?.fontFamily === 'Literata' && headings.join(' ').includes(textsOf(node).join(' ')))
        .map((node) => Number(node.props.style?.fontSize));
    expect(sizesOf(['Watch it work', 'Find the slips'])).toEqual([42, 42]);
    const long = ['What Chekhov wrote to a younger writer', 'How to give constructive feedback in three parts'];
    expect(Math.max(...sizesOf(long))).toBeLessThan(42);
    expect(sizesOf(['A step that goes on and on '.repeat(5), 'The second step'])).toHaveLength(1);
  });
});

describe('the pictures of the app’s own pages in ten languages', () => {
  it.each(pictures)('$page in $language keeps every word inside its room', ({ card }) => {
    const column = card.piece === null ? wideColumn : narrowColumn;
    const lines = [...card.title, card.titleAccent].filter((text) => text !== '').map(lineOf);
    const fitted = fitPage(lines, card.line, column);
    for (const line of fitted.titleLines) expect(titleLineWidth(line, fitted.titleSize)).toBeLessThanOrEqual(column.width);
    // A title this small would mean that a page needs a shorter heading.
    expect(fitted.titleSize).toBeGreaterThanOrEqual(44);
    const words = [...card.title, card.titleAccent, card.line, card.button, ...(card.piece ? pieceTexts(card.piece) : [])];
    for (const text of words) {
      expect(text).not.toContain('{{');
      expect(fontsHold(text), text).toBe(true);
    }
    expect(card.button).not.toBe('');
  });

  it('shows no last name on its own page, because a last name belongs to real families', () => {
    const lastNames = pictures.filter(({ page }) => page === 'lastNames');
    expect(lastNames.map(({ card }) => card.piece)).toEqual(lastNames.map(() => null));
  });
});
