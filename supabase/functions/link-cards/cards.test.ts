/**
 * Unit tests for the link preview cards' drawings (NEWLOOK-13b, boards P02, P03 and P07): what
 * each card holds, the P07 rules (no cover colour on an Adult story with sexual content, "For mature
 * readers", no fast-moving numbers on a writer card, alt text on every card) and the letters the
 * fonts can draw. The drawing library itself only runs in the Edge Function, so these read the
 * plain trees drawings.ts builds.
 */
import { describe, expect, it } from 'vitest';

import englishWords from '../../../src/locales/en/linkCards.json';
import romanianWords from '../../../src/locales/ro/linkCards.json';
import { linkPreviewPalette } from '../../../server/link-preview-palette';

import { canDrawCard } from './can-draw';
import {
  cardColours,
  cardTitleSize,
  chaptersPhrase,
  coverColourFor,
  coverTitleSize,
  countPhrase,
  type CardBrand,
  type CardChild,
  type CardNode,
  type CardWords,
  type StoryCardDetails,
  type WriterCardDetails,
} from './cards';
import { cardAltText, cardTreeFor } from './drawings';

/** A data: address of an SVG, as index.ts makes it. */
function svgAddress(svg: string): string {
  return `data:image/svg+xml;base64,${btoa(svg)}`;
}

/** The stand-in cat in one color. */
function catIn(colour: string): string {
  return svgAddress(`<svg fill="${colour}"/>`);
}

/** A stand-in brand: tests never type the product's real name (CLAUDE.md, names are settings). */
const brand: CardBrand = { name: 'Example', mark: 'data:image/svg+xml;base64,AC==', markOnDark: svgAddress('<svg fill="#F6F0F8"/>') };
const english: CardWords = englishWords;
const romanian: CardWords = romanianWords;

/** An Everyone story with a drawn violet cover. */
function story(overrides: Partial<StoryCardDetails> = {}): StoryCardDetails {
  return {
    kind: 'story',
    language: 'en',
    title: 'The Lantern Keeper',
    writer: 'Mara Ilie',
    blurb: 'A girl who keeps the last lantern on the coast hears a ship that is not there.',
    rating: 'all_ages',
    category_slug: 'fiction',
    genre: 'Fantasy',
    completion: 'ongoing',
    chapter_count: 15,
    year: null,
    cover: { kind: 'drawn', background: 'violet', style: 'label' },
    ...overrides,
  };
}

/** A writer with a line. */
function writer(overrides: Partial<WriterCardDetails> = {}): WriterCardDetails {
  return { kind: 'writer', language: 'en', name: 'Mara Ilie', line: 'Sea stories and small towns.', story_count: 3, chapter_count: 41, ...overrides };
}

/**
 * Every word a card draws, in order, so tests can ask what a reader would see.
 *
 * @param child - a card or part of one
 * @returns the texts
 */
function textsOf(child: CardChild | CardChild[] | undefined): string[] {
  if (child === undefined) return [];
  if (Array.isArray(child)) return child.flatMap((part) => textsOf(part));
  if (typeof child === 'string') return [child];
  return textsOf(child.props.children);
}

/**
 * Every node of a card, depth first.
 *
 * @param node - the card
 * @returns the nodes
 */
function nodesOf(node: CardChild): CardNode[] {
  if (typeof node === 'string') return [];
  const children = node.props.children;
  let list: CardChild[] = [];
  if (Array.isArray(children)) list = children;
  else if (children !== undefined) list = [children];
  return [node, ...list.flatMap((child) => nodesOf(child))];
}

describe('the story card (board P02)', () => {
  it('shows the title, by the writer on its own line, the genre and state under it, and Start reading', () => {
    const texts = textsOf(cardTreeFor(story(), english, brand));
    // The first words are the title on the cover's paper label; the card's title takes two
    // balanced lines beside the cover. Nothing stands above the title, and the button stands alone
    // (Robert, 1 Jan 2027).
    expect(texts).toEqual(['The Lantern Keeper', 'The', 'Lantern Keeper', 'by Mara Ilie', 'Fantasy · Ongoing', 'Start reading']);
  });

  it('leaves the blurb to the page description, and names the category when there is no genre', () => {
    const texts = textsOf(cardTreeFor(story({ genre: null }), english, brand));
    expect(texts.join(' ')).not.toContain('last lantern');
    expect(texts).toContain('Fiction · Ongoing');
  });

  it('draws Start reading in the cover’s color, 88 px tall with 36 px words', () => {
    const card = cardTreeFor(story(), english, brand);
    const button = nodesOf(card).find((node) => node.props.children === 'Start reading');
    expect(button?.props.style).toMatchObject({ background: linkPreviewPalette.violet, color: '#FFE98A', height: 88, fontSize: 36, borderRadius: 16 });
  });

  it('draws an Everyone story’s drawn cover in its own colour', () => {
    expect(coverColourFor(story())).toBe(linkPreviewPalette.violet);
  });

  it('draws an Everyone story’s automatic cover in the automatic design’s colour', () => {
    const automatic = story({ cover: { kind: 'automatic', background: 'pink', style: null } });
    expect(coverColourFor(automatic)).toBe(linkPreviewPalette.pink);
  });

  it('draws an official national anthem’s cover in its flag’s colour (ANTHEM-FLAGS-1)', () => {
    const anthem = (flag: string | null) =>
      story({ cover: { kind: 'automatic', background: 'pink', style: null, anthem_flag: flag } });
    // Afghanistan's Republic flag reads green, France's ink and Japan's raspberry (DESIGN's map).
    expect(coverColourFor(anthem('AF'))).toBe(linkPreviewPalette.green);
    expect(coverColourFor(anthem('FR'))).toBe(linkPreviewPalette.ink);
    expect(coverColourFor(anthem('JP'))).toBe(linkPreviewPalette.raspberry);
    // No flag, or a country with no flag file, keeps the cover's own colour.
    expect(coverColourFor(anthem(null))).toBe(linkPreviewPalette.pink);
    expect(coverColourFor(anthem('ZZ'))).toBe(linkPreviewPalette.pink);
  });

  it('falls back to ink when the details carry no colour the palette knows', () => {
    expect(coverColourFor(story({ cover: { kind: 'upload', background: null, style: null } }))).toBe(
      linkPreviewPalette.ink,
    );
  });

  it('draws a Young Adult or 16+ story’s cover in its own colour (Robert, 11 Dec 2026)', () => {
    expect(coverColourFor(story({ rating: '13_plus' }))).toBe(linkPreviewPalette.violet);
    expect(coverColourFor(story({ rating: '16_plus' }))).toBe(linkPreviewPalette.violet);
  });

  it('draws an Adult story’s cover in its colour unless it is marked plain (sexual content)', () => {
    const adultCover = { kind: 'drawn', background: 'violet', style: 'label' };
    expect(coverColourFor(story({ rating: '18_plus', cover: { ...adultCover, plain: false } }))).toBe(
      linkPreviewPalette.violet,
    );
    expect(coverColourFor(story({ rating: '18_plus', cover: { ...adultCover, plain: true } }))).toBeNull();
  });

  it('keeps the plain cover for any Adult story whose details carry no plain flag', () => {
    expect(coverColourFor(story({ rating: '18_plus' }))).toBeNull();
  });

  it('says "For mature readers" on an Adult story and sits it on the box colour', () => {
    const card = cardTreeFor(story({ rating: '18_plus' }), english, brand);
    expect(textsOf(card)).toContain('Fantasy · For mature readers');
    expect(card.props.style?.background).toBe(cardColours.box);
  });

  it('keeps "For mature readers" when the genre is too long for the line, or the title for the card', () => {
    const long = { rating: '18_plus' as const, genre: 'Historical fiction and family sagas' };
    expect(textsOf(cardTreeFor(story(long), english, brand))).toContain('For mature readers');
    const title = 'The very long and winding account of everything that happened to the keeper’s daughter '.repeat(3);
    expect(textsOf(cardTreeFor(story({ ...long, title }), english, brand))).toContain('For mature readers');
  });

  it('gives a Young Adult story the card that goes with its cover, without the mature line', () => {
    const card = cardTreeFor(story({ rating: '13_plus' }), english, brand);
    expect(textsOf(card).join(' ')).not.toContain('For mature readers');
    expect(card.props.style?.background).toBe('#FFE98A');
  });

  it('carries one big cat cropped by the bottom-right corner, never a typed product name (Version 47, 48)', () => {
    const card = cardTreeFor(story(), english, brand);
    const pictures = nodesOf(card).filter((node) => node.type === 'img');
    expect(pictures.map((picture) => picture.props.src)).toEqual([catIn(linkPreviewPalette.violet)]);
    const cat = pictures[0];
    expect(cat?.props.width).toBe(300);
    expect(cat?.props.style).toMatchObject({ position: 'absolute', right: -48, bottom: -84 });
    // The cat is drawn first, so the words are painted over it.
    const parts = Array.isArray(card.props.children) ? card.props.children : [];
    expect(parts[0]).toBe(cat);
    expect(textsOf(card)).not.toContain('Example');
  });

  it('writes the chapter count in Romanian plural forms', () => {
    // The phrase reaches the card's facts and the alt text; on the card it drops when the
    // button leaves it no room (Version 96, rule 8).
    expect(chaptersPhrase(story({ language: 'ro', chapter_count: 20 }), romanian)).toBe('20 de capitole');
    expect(countPhrase('ro', { one: '{{count}} capitol', few: '{{count}} capitole', other: '{{count}} de capitole' }, 1)).toBe(
      '1 capitol',
    );
    expect(countPhrase('ro', { one: '{{count}} capitol', few: '{{count}} capitole', other: '{{count}} de capitole' }, 3)).toBe(
      '3 capitole',
    );
  });
});

describe('the classic card (board P03, Version 49)', () => {
  const opening = 'Omul să fie mulțumit cu sărăcia sa, căci, dacă e vorba, nu bogăția, ci liniștea colibei tale te face fericit.';

  it('takes its cover’s color: the opening line as a big quote, then "Title by Author", its kind and Read free', () => {
    const classic = story({ kind: 'classic', title: 'Moara cu noroc', writer: 'Ioan Slavici', year: 1881, opening });
    const card = cardTreeFor(classic, english, brand);
    const texts = textsOf(card).join(' ');
    expect(card.props.style?.background).toBe(linkPreviewPalette.violet);
    expect(texts).toContain('\u201C');
    expect(texts).toContain('Omul să fie mulțumit');
    expect(texts).toContain('Moara cu noroc by Ioan Slavici');
    expect(texts).toContain('Fantasy · Classic');
    expect(texts).toContain('Read free');
    expect(texts).not.toContain('Public domain');
    const pictures = nodesOf(card).filter((node) => node.type === 'img');
    expect(pictures.map((picture) => picture.props.src)).toEqual([catIn('#FFE98A')]);
  });

  it('falls back to the title, the author and "Classic" when there is no opening line', () => {
    const classic = story({ kind: 'classic', title: 'Moara cu noroc', writer: 'Ioan Slavici', year: 1881 });
    const texts = textsOf(cardTreeFor(classic, english, brand)).join(' ');
    expect(texts).toContain('by Ioan Slavici Fantasy · Classic Read free');
    expect(texts).toContain('Moara cu noroc');
    expect(texts).toContain('by Ioan Slavici');
  });

  it('puts "by Author" on its own line, 8 px under the title, and never cuts the author (Version 98)', () => {
    const writer = 'Mihail Kogălniceanu și Vasile Alecsandri, după o culegere de povești populare';
    const classic = story({ kind: 'classic', title: 'Moara cu noroc', writer, year: 1881, opening });
    const card = cardTreeFor(classic, english, brand);
    const texts = textsOf(card);
    expect(texts.join(' ')).toContain('Moara cu noroc');
    expect(texts.join(' ')).toContain('populare');
    const pulled = nodesOf(card).filter((node) => node.props.style?.marginTop === -8);
    expect(pulled).toHaveLength(1);
    expect(textsOf(pulled[0]).join(' ')).toBe(`by ${writer}`);
  });

  it('says "de Autor" in Romanian', () => {
    const classic = story({ kind: 'classic', title: 'Moara cu noroc', writer: 'Ioan Slavici', year: 1881, opening });
    expect(textsOf(cardTreeFor(classic, romanian, brand)).join(' ')).toContain('de Ioan Slavici');
  });

  it('quotes the opening line in the alt text', () => {
    const classic = story({ kind: 'classic', title: 'Moara cu noroc', writer: 'Ioan Slavici', year: 1881, opening });
    const alt = cardAltText(classic, english, brand.name);
    expect(alt).toMatch(/^\u201COmul să fie mulțumit cu sărăcia sa, căci, dacă e vorba,.*\u201D From Moara cu noroc by Ioan Slavici\.$/);
  });
});

describe('the card of a historical document (HISTDOC-1, board B25)', () => {
  const historical = story({
    kind: 'classic',
    title: 'The Communist Manifesto',
    writer: 'Karl Marx',
    year: 1848,
    rating: '18_plus',
    historical_document: true,
    opening: null,
    cover: { kind: 'automatic', background: 'raspberry', style: 'label', plain: true },
  });

  it('says "Historical text" and "Adult" with the title and "by Author", and quotes nothing', () => {
    const texts = textsOf(cardTreeFor(historical, english, brand)).join(' ');
    expect(texts).toContain('Historical text');
    expect(texts).toMatch(/Adult/);
    expect(texts).toContain('The Communist Manifesto');
    expect(texts).toContain('by Karl Marx');
    expect(texts).not.toContain('\u201C');
    expect(texts).not.toContain('For mature readers');
  });

  it('draws the plain cover, never its colour', () => {
    expect(coverColourFor(historical)).toBeNull();
  });

  it('says "Document istoric" and "Adult" in Romanian', () => {
    const texts = textsOf(cardTreeFor(historical, romanian, brand)).join(' ');
    expect(texts).toContain('Document istoric');
    expect(texts).toMatch(/Adult/);
  });
});

describe('the writer card (board P03)', () => {
  it('shows the first letter of an @username in the circle, not the "@" (Version 94)', () => {
    const texts = textsOf(cardTreeFor(writer({ name: '@inkwolf' }), english, brand));
    expect(texts[0]).toBe('I');
    expect(texts).toContain('@inkwolf');
  });

  it('shows the name, the line and the story count, the chapter count dropping first (Version 96)', () => {
    const texts = textsOf(cardTreeFor(writer(), english, brand)).join(' ');
    expect(texts).toContain('Mara Ilie');
    expect(texts).toContain('Sea stories and small towns.');
    expect(texts).toContain('3 stories');
    // "3 stories · 41 chapters" is wider than the room beside See stories: the last fact drops.
    expect(texts).not.toContain('41 chapters');
  });

  it('shows no likes, reads or followers, numbers that move fast (P07)', () => {
    const texts = textsOf(cardTreeFor(writer(), english, brand)).join(' ').toLowerCase();
    expect(texts).not.toMatch(/like|read|follow/);
  });
});

describe('alt text (P07: every card has one)', () => {
  it('drops a story title’s own full stop before the alt text goes on', () => {
    const alt = cardAltText(story({ title: 'The winter of 1977.' }), english, 'Example');
    expect(alt).toBe('The winter of 1977 by Mara Ilie, a story on Example.');
  });

  it('names the story, its writer and the site', () => {
    expect(cardAltText(story(), english, brand.name)).toBe('The Lantern Keeper by Mara Ilie, a story on Example.');
  });

  it('says a mature story is for mature readers', () => {
    expect(cardAltText(story({ rating: '18_plus' }), english, brand.name)).toContain('for mature readers');
  });

  it('names a writer and their stories in Romanian', () => {
    expect(cardAltText(writer({ language: 'ro' }), romanian, brand.name)).toBe('Mara Ilie scrie pe Example: 3 povești.');
  });
});

describe('title sizes (DoD: a title is never cut)', () => {
  it('keeps the cover title at 10% of the cover’s width for a short title', () => {
    expect(coverTitleSize('Fog', 300)).toBe(30);
  });

  it('shrinks a very long cover title only down to 11 px', () => {
    expect(coverTitleSize('A'.repeat(2000), 300)).toBe(11);
  });

  it('steps the card title down for longer titles', () => {
    expect(cardTitleSize('Short').fontSize).toBe(84);
    expect(cardTitleSize('A'.repeat(40)).fontSize).toBe(72);
    expect(cardTitleSize('A'.repeat(70)).fontSize).toBe(48);
    expect(cardTitleSize('A'.repeat(120)).fontSize).toBe(40);
  });
});

describe('letters the card fonts can draw', () => {
  it('draws Latin with Romanian letters, Cyrillic, Greek and Vietnamese', () => {
    expect(canDrawCard(story({ title: 'Țara de dincolo de negură' }))).toBe(true);
    expect(canDrawCard(story({ title: 'Война и мир' }))).toBe(true);
    expect(canDrawCard(story({ title: 'Οδύσσεια' }))).toBe(true);
    expect(canDrawCard(story({ title: 'Truyện Kiều' }))).toBe(true);
  });

  it('refuses Arabic, Chinese and emoji, so the page keeps the colour square', () => {
    expect(canDrawCard(story({ title: 'ألف ليلة وليلة' }))).toBe(false);
    expect(canDrawCard(writer({ name: '李白' }))).toBe(false);
    expect(canDrawCard(story({ blurb: 'A story about the sea 🌊' }))).toBe(false);
  });
});
