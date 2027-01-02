/**
 * The approved drawn cover designs and their colours (story S1-E3-01; decided 16 Oct 2026), moved
 * to the twelve new-look colours in NEWLOOK-1b (Rules › Cover colours, board Q01).
 */
import { describe, expect, it } from 'vitest';

import { contrastRatio } from '@/lib/contrast';
import englishWriting from '@/locales/en/writing.json';
import romanianWriting from '@/locales/ro/writing.json';

import {
  classicCoverColourKeys,
  coverAccentPart,
  coverColourKeys,
  coverDesignKeys,
  coverDesigns,
  coverPalette,
  defaultChoiceFor,
  legacyColourMap,
  legacyCoverPalette,
  newLookCoverPalette,
  pickableColourFor,
  pickableDesignFor,
  titleColourOn,
  titleSurfaceFor,
  writerColourKeys,
  writerCoverDesignKeys,
  writerCoverDesigns,
} from './coverDesigns';
import { coverArtwork } from './coverArtwork';

describe('cover designs', () => {
  it('offer writers the twelve colours and the 13 patterns', () => {
    expect(writerCoverDesigns).toHaveLength(25);
    expect(writerCoverDesigns.filter((design) => design.kind === 'plain')).toHaveLength(12);
    expect(writerCoverDesigns.filter((design) => design.kind !== 'plain')).toHaveLength(13);
    expect(coverDesigns.map((design) => design.key)).toEqual([...coverDesignKeys]);
    expect(writerCoverDesigns.map((design) => design.key)).toEqual([...writerCoverDesignKeys]);
    // G9c's three and the brand page's three (23 Nov 2026) are marked "New".
    expect(
      coverDesigns.filter((design) => design.isNew === true).map((design) => design.key),
    ).toEqual(['arches', 'rings', 'forestwaves', 'blushdots', 'skylines', 'goldgrid']);
  });

  it('list the twelve colours in the picker order of the Rules tab, with the board values', () => {
    expect(writerColourKeys).toEqual([
      'ink',
      'violet',
      'raspberry',
      'coral',
      'orange',
      'yellow',
      'green',
      'turquoise',
      'sky',
      'blue',
      'lilac',
      'pink',
    ]);
    expect(newLookCoverPalette.raspberry).toBe('#CA064B');
    expect(newLookCoverPalette.ink).toBe('#2A0E33');
    expect(newLookCoverPalette.pink).toBe('#FFD3F0');
    // S1-E20-06: a classic never takes the strong blue.
    expect(classicCoverColourKeys).toEqual(writerColourKeys.filter((key) => key !== 'blue'));
  });

  it('give every default colour of a writer design one of the twelve', () => {
    for (const design of writerCoverDesigns) {
      expect(writerColourKeys).toContain(design.background);
      expect(writerColourKeys).toContain(design.accent);
    }
  });

  it('write white words on the five dark colours and Revolver on the seven light ones', () => {
    // Rules › Cover colours: every pair reaches 5:1 or more.
    const whiteOn = writerColourKeys.filter(
      (colour) => titleColourOn(coverPalette[colour]) === '#FFFFFF',
    );
    expect(whiteOn).toEqual(['ink', 'violet', 'raspberry', 'green', 'blue']);
    // Green with white is 4.9993:1, which the board and the Rules tab round to 5.0:1; every pair
    // clears the 4.5:1 the DoD asks for with room to spare.
    for (const colour of writerColourKeys) {
      const surface = coverPalette[colour];
      expect(contrastRatio(surface, titleColourOn(surface))).toBeGreaterThanOrEqual(4.99);
    }
  });

  it('keep the retired colours drawable in their old colour until the migration moves them', () => {
    // A story saved with plum before the move still draws plum (NEWLOOK-1b, done when 3).
    expect(coverPalette.plum).toBe(legacyCoverPalette.plum);
    expect(coverPalette.gold).toBe('#E6C24C');
    expect(coverColourKeys).toHaveLength(23);
    const retired = coverDesigns.filter((design) => design.isRetired === true);
    expect(retired.map((design) => design.key)).toEqual([
      'plum',
      'gold',
      'blush',
      'sage',
      'paper',
      'crimson',
      'seaglass',
      'peach',
      'pistachio',
      'candy',
      'linkblue',
      'classic_luceafarul',
      'classic_the_raven',
      'classic_goblin_market',
    ]);
    // The painted backdrops are gone: the three classics draw as plain covers until they move.
    for (const design of retired) expect(design.kind).toBe('plain');
  });

  it('move every older colour to the twelve by the approved map', () => {
    expect(Object.keys(legacyColourMap)).toEqual(Object.keys(legacyCoverPalette));
    for (const target of Object.values(legacyColourMap)) expect(writerColourKeys).toContain(target);
    expect(pickableColourFor('plum')).toBe('ink');
    expect(pickableColourFor('gold')).toBe('yellow');
    expect(pickableColourFor('linkblue')).toBe('blue');
    // Lilac is a new-look name too, so a lilac saved after the move stays lilac.
    expect(pickableColourFor('lilac')).toBe('lilac');
    expect(pickableDesignFor('sage')).toBe('sky');
    expect(pickableDesignFor('stripes')).toBe('stripes');
    expect(pickableDesignFor('classic_the_raven')).toBe('ink');
  });

  it('give the title at least 4.5:1 contrast for every background and accent pair', () => {
    // Every design × background × accent: 25 × 12 × 12 = 3,600 choices.
    const choices = writerCoverDesigns.flatMap((design) =>
      writerColourKeys.flatMap((background) =>
        writerColourKeys.map((accent) => ({ design: design.key, background, accent })),
      ),
    );
    const weakPairs = choices
      .map((choice) => {
        const { surface } = titleSurfaceFor(choice);
        return { choice, ratio: contrastRatio(surface, titleColourOn(surface)) };
      })
      .filter((pair) => pair.ratio < 4.5);
    expect(choices).toHaveLength(3600);
    expect(weakPairs).toEqual([]);
  });

  it('put a solid box behind the title on every patterned design, so no line crosses it', () => {
    // Bundle FIXES-1b (Robert, 5 Nov 2026): the grid's lines used to run through the title.
    const choices = writerCoverDesigns.flatMap((design) =>
      writerColourKeys.flatMap((background) =>
        writerColourKeys.map((accent) => ({ design, background, accent })),
      ),
    );
    for (const { design, background, accent } of choices) {
      const { boxFill, surface } = titleSurfaceFor({ design: design.key, background, accent });
      // A plain cover has no pattern, so no box; on every other design the box is the colour the
      // title is read against.
      const expectedBox = design.kind === 'plain' ? null : surface;
      expect(boxFill).toBe(expectedBox);
    }
  });

  it('read the grid design’s title clearly even when its lines are the title’s colour', () => {
    // The case Robert saw: dark lines on a pale cover, and a dark title on top of them.
    const { boxFill, surface } = titleSurfaceFor({
      design: 'grid',
      background: 'sky',
      accent: 'ink',
    });
    expect(boxFill).toBe(coverPalette.sky);
    expect(contrastRatio(surface, titleColourOn(surface))).toBeGreaterThanOrEqual(4.5);
  });

  it('gives each design its board default colours, moved to the twelve by the approved map', () => {
    // Stripes was plum and gold: plum becomes Ink and gold Yellow.
    expect(defaultChoiceFor('stripes')).toEqual({
      design: 'stripes',
      background: 'ink',
      accent: 'yellow',
    });
    expect(defaultChoiceFor('waves').accent).toBe('violet');
    expect(defaultChoiceFor('arches')).toEqual({
      design: 'arches',
      background: 'ink',
      accent: 'violet',
    });
    // Sage and paper become Sky; blush becomes Pink.
    expect(defaultChoiceFor('forestwaves').background).toBe('sky');
    expect(defaultChoiceFor('blushdots')).toEqual({
      design: 'blushdots',
      background: 'pink',
      accent: 'ink',
    });
    expect(defaultChoiceFor('goldgrid')).toEqual({
      design: 'goldgrid',
      background: 'yellow',
      accent: 'sky',
    });
  });

  it('draw the brand page patterns in the accent colour, as artwork on the cover', () => {
    expect(coverArtwork('blushdots').fillPath).not.toBe('');
    expect(coverArtwork('skylines').strokePath).not.toBe('');
    expect(coverArtwork('goldgrid').strokePath).not.toBe('');
    expect(coverAccentPart('goldgrid')).toBe('pattern');
  });

  it('name every design and colour in English and Romanian, so the picker never shows a key', () => {
    for (const locale of [englishWriting, romanianWriting]) {
      const designNames: Record<string, string> = locale.cover.designNames;
      const colourNames: Record<string, string> = locale.cover.colourNames;
      for (const key of coverDesignKeys) expect(designNames[key]).toBeTruthy();
      for (const key of coverColourKeys) expect(colourNames[key]).toBeTruthy();
    }
  });
});
