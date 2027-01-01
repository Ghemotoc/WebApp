/**
 * Tests for the colors of a work's link card (card-look.ts; Robert, 1 Jan 2027): every pair can be
 * read, a card with a cover and a classic's card take their own table, a plain cover never shows its real color,
 * and the words that protect readers fit on the card in every language.
 */
import { describe, expect, it } from 'vitest';

import { linkPreviewPalette } from '../../../server/link-preview-palette.ts';

import { coverColourNames, lookBesideCover, lookWithoutCover, type CardLook } from './card-look.ts';
import { COVER_WIDTH, wordsWidthBeside } from './card-parts.ts';
import { cardWordsByLanguage } from './card-words.ts';
import { cardColours } from './cards.ts';
import { fitQuietLine } from './fit.ts';

/** A color's relative luminance (WCAG 2.2). */
function luminance(hex: string): number {
  const [red = 0, green = 0, blue = 0] = [1, 3, 5].map((start) => {
    const value = parseInt(hex.slice(start, start + 2), 16) / 255;
    return value <= 0.04045 ? value / 12.92 : ((value + 0.055) / 1.055) ** 2.4;
  });
  return 0.2126 * red + 0.7152 * green + 0.0722 * blue;
}

/** The contrast between two colors, 1 to 21. */
function contrast(first: string, second: string): number {
  const [light = 0, dark = 0] = [luminance(first), luminance(second)].sort((a, b) => b - a);
  return (light + 0.05) / (dark + 0.05);
}

/** A work with a drawn cover of one color. */
function work(background: string, plain = false) {
  return { rating: 'all_ages' as const, cover: { kind: 'drawn', background, style: null, plain } };
}

/** Checks that one card can be read and its button and cat can be seen. */
function expectReadable(look: CardLook) {
  expect(contrast(look.words, look.background)).toBeGreaterThanOrEqual(4.5);
  expect(contrast(look.button.words, look.button.background)).toBeGreaterThanOrEqual(4.5);
  expect(contrast(look.button.background, look.background)).toBeGreaterThanOrEqual(4.5);
  expect(contrast(look.cat, look.background)).toBeGreaterThanOrEqual(4.5);
}

describe('the colors of a work’s link card', () => {
  it.each(coverColourNames)('can be read for a %s cover, with the cover on the card and without it', (name) => {
    expectReadable(lookBesideCover(work(name)));
    expectReadable(lookWithoutCover(work(name)));
  });

  it('gives a green cover a pale pink card with a green button and cat', () => {
    const look = lookBesideCover(work('green'));
    expect(look.background).toBe('#FFF0FA');
    expect(look.button).toEqual({ background: linkPreviewPalette.green, words: '#FFF0FA' });
    expect(look.cat).toBe(linkPreviewPalette.green);
  });

  it.each([
    ['blue', '#FFE98A', linkPreviewPalette.blue],
    ['sky', linkPreviewPalette.ink, linkPreviewPalette.sky],
    ['yellow', linkPreviewPalette.violet, '#FFE98A'],
    ['turquoise', linkPreviewPalette.raspberry, cardColours.white],
  ])('gives a %s cover the card %s, with the button and the cat in %s', (name, card, accent) => {
    expect(lookBesideCover(work(name))).toMatchObject({ background: card, cat: accent, button: { words: card } });
  });

  it('gives a yellow classic a yellow card with an ink button and cat', () => {
    const look = lookWithoutCover(work('yellow'));
    expect(look.background).toBe(linkPreviewPalette.yellow);
    expect(look.cat).toBe(linkPreviewPalette.ink);
  });

  it('never shows the real color of a work with a plain cover', () => {
    const plain = lookBesideCover(work('green', true));
    expectReadable(plain);
    expect(plain.background).toBe(cardColours.box);
    expect(JSON.stringify(plain)).not.toContain(linkPreviewPalette.green);
    expect(lookWithoutCover(work('green', true))).toEqual(plain);
  });

  it.each(Object.entries(cardWordsByLanguage))('keeps the words for mature and historical works whole in %s', (_, { card }) => {
    const room = wordsWidthBeside(COVER_WIDTH);
    for (const text of [card.forMatureReaders, `${card.historicalDocument} · ${card.adult}`]) {
      expect(fitQuietLine(text, room).lines).toEqual([text]);
    }
  });
});
