/**
 * Tests for the saved form of a page's address and which addresses take staff's search words
 * (bundle SEO-META-1).
 */
import { describe, expect, it } from 'vitest';

import { pageSearchAddressOf, takesPageSearchWords, withSiteNameIn } from './pageSearchAddress';

describe('pageSearchAddressOf', () => {
  it('finds the same page whatever the spelling of its address', () => {
    expect(pageSearchAddressOf('/discover/')).toBe('/discover');
    expect(pageSearchAddressOf('/Discover?ref=1#top')).toBe('/discover');
    expect(pageSearchAddressOf('/ro/ro/help')).toBe('/help');
    expect(pageSearchAddressOf('/discover/t/%C8%98tiin%C8%9B%C4%83')).toBe('/discover/t/știință');
  });

  it('keeps the home page as a slash and a broken escape as written', () => {
    expect(pageSearchAddressOf('/')).toBe('/');
    expect(pageSearchAddressOf('/discover/t/%E0%A4%A')).toBe('/discover/t/%e0%a4%a');
  });
});

describe('takesPageSearchWords', () => {
  it('opens the fixed pages, genre, tag, category and legal pages', () => {
    for (const address of [
      '/discover',
      '/forums',
      '/help',
      '/sign-up',
      '/discover/g/fantasy',
      '/legal/terms',
    ]) {
      expect(takesPageSearchWords(address)).toBe(true);
    }
  });

  it('leaves out pages with their own editor and everything else', () => {
    for (const address of [
      '/',
      '/help/how-to-report',
      '/c/plans',
      '/s/a-story',
      '/forums/space/1',
    ]) {
      expect(takesPageSearchWords(address)).toBe(false);
    }
  });
});

describe('withSiteNameIn', () => {
  it('puts the site name where staff wrote the placeholder', () => {
    expect(withSiteNameIn('Read free stories · {{productName}}', 'SiteName')).toBe(
      'Read free stories · SiteName',
    );
  });
});
