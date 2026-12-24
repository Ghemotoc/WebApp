/**
 * Tests for heroLook (bundle LANDING-FIX-1b): each landing page's hero takes its own look from
 * its product picture, and the Write and Read heroes take in the page's editor or first chapter.
 * ABOUT-3 adds the About us page's cover wall look and its nine sections.
 * Calls: heroLookOf, heroPartnerOf, isSignatureKind and isAboutKind.
 */
import { describe, expect, it } from 'vitest';

import type { LandingBlock } from '@/schemas/landingPages';

import { heroLookOf, heroPartnerOf, isAboutKind, isSignatureKind } from './heroLook';

/** A hero with the given product picture. */
function heroWith(showcase?: LandingBlock['showcase']): LandingBlock {
  return { id: 'hero', kind: 'hero', showcase, en: { title: 'Write' }, ro: { title: 'Scrie' } };
}

const tryEditor: LandingBlock = { id: 'try', kind: 'try_editor', en: {}, ro: {} };
const firstChapter: LandingBlock = { id: 'first', kind: 'first_chapter', en: {}, ro: {} };
const blocks = [heroWith('editor'), firstChapter, tryEditor];

describe('heroLookOf', () => {
  it('takes the look from the product picture, and the plain look without one', () => {
    expect(heroLookOf(heroWith('forum'))).toBe('forum');
    expect(heroLookOf(heroWith())).toBe('plain');
    expect(heroLookOf(undefined)).toBe('plain');
  });
});

describe('heroPartnerOf', () => {
  it('gives the Write hero the try-it editor and the Read hero the first chapter', () => {
    expect(heroPartnerOf(heroWith('editor'), blocks)).toBe(tryEditor);
    expect(heroPartnerOf(heroWith('reader'), blocks)).toBe(firstChapter);
  });

  it('gives a product page’s hero the page’s first try box (S1-E11-92)', () => {
    const tryPlay: LandingBlock = { id: 'play', kind: 'try_play', en: {}, ro: {} };
    expect(heroPartnerOf(heroWith('tool'), [firstChapter, tryPlay])).toBe(tryPlay);
    // The Write page's own box is the editor (S1-E11-93).
    expect(heroPartnerOf(heroWith('tool'), blocks)).toBe(tryEditor);
  });

  it('gives the other heroes nothing, and nothing when the page has no such block', () => {
    expect(heroPartnerOf(heroWith('forum'), blocks)).toBeUndefined();
    expect(heroPartnerOf(heroWith('editor'), [heroWith('editor')])).toBeUndefined();
  });
});

describe('isSignatureKind', () => {
  it('knows the five signature sections and nothing else', () => {
    expect(isSignatureKind('noticeboard')).toBe(true);
    expect(isSignatureKind('facts_table')).toBe(true);
    expect(isSignatureKind('cards')).toBe(false);
  });
});

describe('the About us page (ABOUT-3)', () => {
  it('gives a hero with the cover wall picture the cover wall look', () => {
    expect(heroLookOf(heroWith('cover_wall'))).toBe('cover_wall');
  });

  it('knows the nine About sections and nothing else', () => {
    expect(isAboutKind('journey')).toBe(true);
    expect(isAboutKind('help_band')).toBe(true);
    expect(isAboutKind('facts_table')).toBe(false);
  });
});
