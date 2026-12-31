/**
 * Tests for the landing pages that are off the site for now (S1-E20-19): src/lib/restingPages.ts.
 */
import { describe, expect, it } from 'vitest';

import { homePathFor, isRestingLandingPage, isRestingPagePath } from './restingPages';

describe('restingPages', () => {
  it('the page about the apps rests and the other pages do not', () => {
    expect(isRestingLandingPage('apps')).toBe(true);
    expect(isRestingLandingPage('partners')).toBe(false);
    expect(isRestingLandingPage('')).toBe(false);
  });

  it('knows the address of a resting page in every language', () => {
    for (const address of ['/c/apps', '/c/apps/', '/ro/c/apps', '/sv/c/apps', '/se/sv/c/apps']) {
      expect(isRestingPagePath(address), address).toBe(true);
    }
    for (const address of ['/', '/c', '/apps', '/c/apps/more', '/c/partners', '/help/apps']) {
      expect(isRestingPagePath(address), address).toBe(false);
    }
  });

  it('leads to the home page in the language of the address', () => {
    expect(homePathFor('/c/apps')).toBe('/');
    expect(homePathFor('/ro/c/apps')).toBe('/ro');
  });
});
