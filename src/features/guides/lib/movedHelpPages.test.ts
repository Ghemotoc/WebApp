/**
 * Unit tests for the forwards from the moved first-story help pages to their guides (story
 * GUIDES-6 criterion 1: "their old addresses forward with a 301").
 */
import { describe, expect, it } from 'vitest';

import { forwardOfMovedHelpPage, guidePathOfMovedHelpPage } from './movedHelpPages';

describe('guidePathOfMovedHelpPage', () => {
  it('leads each first-story page to its Start guide', () => {
    expect(guidePathOfMovedHelpPage('first-story-1-first-chapter')).toBe(
      '/guides/start/your-first-chapter',
    );
    expect(guidePathOfMovedHelpPage('first-story-2-show-then-tell')).toBe(
      '/guides/start/show-then-tell',
    );
    expect(guidePathOfMovedHelpPage('first-story-3-keeping-it-yours')).toBe(
      '/guides/start/keeping-the-work-yours',
    );
  });

  it('leaves every other help page where it is', () => {
    expect(guidePathOfMovedHelpPage('writers-rights')).toBeNull();
  });
});

describe('forwardOfMovedHelpPage', () => {
  it('forwards the older address without a place', () => {
    expect(forwardOfMovedHelpPage('/help/first-story-1-first-chapter')).toBe(
      '/guides/start/your-first-chapter',
    );
  });

  it('keeps the country and language, with or without a closing slash', () => {
    expect(forwardOfMovedHelpPage('/ro/ro/help/first-story-2-show-then-tell/')).toBe(
      '/ro/ro/guides/start/show-then-tell',
    );
  });

  it('answers null for any other address', () => {
    expect(forwardOfMovedHelpPage('/ro/en/help/writers-rights')).toBeNull();
    expect(forwardOfMovedHelpPage('/help')).toBeNull();
    expect(forwardOfMovedHelpPage('/ro/en/guides/start/show-then-tell')).toBeNull();
  });
});
