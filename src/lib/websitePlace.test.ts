/**
 * Tests for websitePlace: the language at the start of a website address (LANG-1, replacing the
 * country-and-language addresses of LOCALISE-1).
 */
import { describe, expect, it } from 'vitest';

import {
  englishAddressForward,
  fallbackPlace,
  isKnownPlace,
  isWebsitePagePath,
  listedLanguagesOf,
  olderAddressForward,
  pageLanguageOf,
  pathAtPlace,
  pathWithoutPlace,
  placeOfPath,
  type WebsiteMarket,
} from './websitePlace';

const markets: WebsiteMarket[] = [
  { countryCode: 'RO', languages: ['ro', 'en'], listedLanguages: ['ro', 'en'] },
  { countryCode: 'SE', languages: ['sv', 'en'], listedLanguages: [] },
  { countryCode: 'GB', languages: ['en'], listedLanguages: ['en'] },
];

const swedish = { country: '', language: 'sv' };
const romanian = { country: '', language: 'ro' };

describe('placeOfPath and pageLanguageOf', () => {
  it('reads the language from the start of an address', () => {
    expect(placeOfPath('/sv/help')).toEqual(swedish);
    expect(placeOfPath('/ro')).toEqual(romanian);
    expect(pageLanguageOf('/ro/help/reporting')).toBe('ro');
  });

  it('reads a plain address as English', () => {
    expect(placeOfPath('/help')).toBeNull();
    expect(pageLanguageOf('/help')).toBe('en');
    expect(pageLanguageOf('/')).toBe('en');
  });

  it('finds no language in an app address', () => {
    expect(placeOfPath('/discover')).toBeNull();
    expect(placeOfPath('/s/a-story/abcd1234')).toBeNull();
    expect(placeOfPath('/en/help')).toBeNull();
    expect(placeOfPath('/SV/help')).toBeNull();
  });
});

describe('pathWithoutPlace and pathAtPlace', () => {
  it('takes the language off and puts it back', () => {
    expect(pathWithoutPlace('/sv/help/reporting')).toBe('/help/reporting');
    expect(pathWithoutPlace('/sv')).toBe('/');
    expect(pathWithoutPlace('/discover')).toBe('/discover');
    expect(pathAtPlace(swedish, '/help/reporting')).toBe('/sv/help/reporting');
    expect(pathAtPlace(swedish, '/')).toBe('/sv');
  });

  it('leaves English at the plain address', () => {
    expect(pathAtPlace(fallbackPlace, '/help')).toBe('/help');
    expect(pathAtPlace(fallbackPlace, '/')).toBe('/');
  });

  it('keeps a query or a place on the page', () => {
    expect(pathAtPlace(romanian, '/#questions')).toBe('/ro#questions');
    expect(pathAtPlace(romanian, '/help?q=cont')).toBe('/ro/help?q=cont');
  });
});

describe('isWebsitePagePath', () => {
  it('knows the website pages from the app pages', () => {
    expect(isWebsitePagePath('/')).toBe(true);
    expect(isWebsitePagePath('/#questions')).toBe(true);
    expect(isWebsitePagePath('/help')).toBe(true);
    expect(isWebsitePagePath('/help/reporting')).toBe(true);
    expect(isWebsitePagePath('/c/autumn-contest')).toBe(true);
    expect(isWebsitePagePath('/helpers')).toBe(false);
    expect(isWebsitePagePath('/guides')).toBe(true);
    expect(isWebsitePagePath('/guides/start/how-to-start-a-story')).toBe(true);
    expect(isWebsitePagePath('/guidesxyz')).toBe(false);
    expect(isWebsitePagePath('/discover')).toBe(false);
    expect(isWebsitePagePath('/legal/terms')).toBe(false);
  });
});

describe('isKnownPlace', () => {
  it('accepts English always and another language once a market offers it', () => {
    expect(isKnownPlace([], fallbackPlace)).toBe(true);
    expect(isKnownPlace(markets, swedish)).toBe(true);
    expect(isKnownPlace(markets, { country: '', language: 'da' })).toBe(false);
  });
});

describe('listedLanguagesOf', () => {
  it('lists each language once, English first', () => {
    expect(listedLanguagesOf(markets)).toEqual(['en', 'ro']);
    expect(listedLanguagesOf([])).toEqual([]);
  });
});

describe('olderAddressForward', () => {
  it('sends an older country-and-language address to its new one', () => {
    expect(olderAddressForward('/se/sv/help')).toBe('/sv/help');
    expect(olderAddressForward('/ro/ro')).toBe('/ro');
    expect(olderAddressForward('/ro/en/c/about')).toBe('/c/about');
    expect(olderAddressForward('/gb/en')).toBe('/');
  });

  it('never reads a new address as an older one', () => {
    expect(olderAddressForward('/ro/help')).toBeNull();
    expect(olderAddressForward('/sv')).toBeNull();
    expect(olderAddressForward('/discover')).toBeNull();
  });
});

describe('englishAddressForward (S1-E11-62)', () => {
  it('takes /en off the front, because English lives at the plain address', () => {
    expect(englishAddressForward('/en/guides/start')).toBe('/guides/start');
    expect(englishAddressForward('/en')).toBe('/');
    expect(englishAddressForward('/en/')).toBe('/');
  });

  it('never leads to another site', () => {
    expect(englishAddressForward('/en//example.com')).toBe('/example.com');
  });

  it('leaves every other address alone', () => {
    expect(englishAddressForward('/guides')).toBeNull();
    expect(englishAddressForward('/ro/guides')).toBeNull();
    expect(englishAddressForward('/end')).toBeNull();
  });
});
