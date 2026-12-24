/**
 * Unit tests for the forwards from the moved first-story help pages to their guides (story
 * GUIDES-6 criterion 1: "their old addresses forward with a 301") and from the short guide that is
 * part of "Show, don't tell" now (S1-E11-69).
 */
import { describe, expect, it } from 'vitest';

import {
  forwardOfMovedPage,
  guidePathOfMovedGuide,
  guidePathOfMovedHelpPage,
} from './movedHelpPages';

describe('guidePathOfMovedHelpPage', () => {
  it('leads each first-story page to its guide in one step', () => {
    expect(guidePathOfMovedHelpPage('first-story-1-first-chapter')).toBe(
      '/guides/start/your-first-chapter',
    );
    expect(guidePathOfMovedHelpPage('first-story-2-show-then-tell')).toBe(
      '/guides/scenes-and-structure/show-and-tell',
    );
    expect(guidePathOfMovedHelpPage('first-story-3-keeping-it-yours')).toBe(
      '/guides/start/keeping-the-work-yours',
    );
  });

  it('leaves every other help page where it is', () => {
    expect(guidePathOfMovedHelpPage('writers-rights')).toBeNull();
  });
});

describe('guidePathOfMovedGuide', () => {
  it('leads the short guide to the full one, and only that guide', () => {
    expect(guidePathOfMovedGuide('start', 'show-then-tell')).toBe(
      '/guides/scenes-and-structure/show-and-tell',
    );
    expect(guidePathOfMovedGuide('start', 'your-first-chapter')).toBeNull();
    expect(guidePathOfMovedGuide('characters', 'show-then-tell')).toBeNull();
  });
});

describe('forwardOfMovedPage', () => {
  it('forwards the older address without a place', () => {
    expect(forwardOfMovedPage('/help/first-story-1-first-chapter')).toBe(
      '/guides/start/your-first-chapter',
    );
  });

  it('keeps the country and language, with or without a closing slash', () => {
    expect(forwardOfMovedPage('/ro/ro/help/first-story-2-show-then-tell/')).toBe(
      '/ro/ro/guides/scenes-and-structure/show-and-tell',
    );
  });

  it('forwards the short guide in every language', () => {
    const fullGuide = '/guides/scenes-and-structure/show-and-tell';
    expect(forwardOfMovedPage('/guides/start/show-then-tell')).toBe(fullGuide);
    expect(forwardOfMovedPage('/guides/start/show-then-tell/')).toBe(fullGuide);
    expect(forwardOfMovedPage('/ro/guides/start/show-then-tell')).toBe(`/ro${fullGuide}`);
    expect(forwardOfMovedPage('/sv/guides/start/show-then-tell')).toBe(`/sv${fullGuide}`);
  });

  it('never forwards a page to itself, so no visitor goes round in circles', () => {
    for (const address of [
      '/guides/start/show-then-tell',
      '/help/first-story-1-first-chapter',
      '/help/first-story-2-show-then-tell',
      '/help/first-story-3-keeping-it-yours',
    ]) {
      expect(forwardOfMovedPage(forwardOfMovedPage(address) ?? '')).toBeNull();
    }
  });

  it('answers null for any other address', () => {
    expect(forwardOfMovedPage('/ro/en/help/writers-rights')).toBeNull();
    expect(forwardOfMovedPage('/help')).toBeNull();
    expect(forwardOfMovedPage('/ro/en/guides/start/your-first-chapter')).toBeNull();
    expect(forwardOfMovedPage('/guides')).toBeNull();
    expect(forwardOfMovedPage('/story/guides/start/show-then-tell')).toBeNull();
  });
});
