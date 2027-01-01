/**
 * Tests for the language kept in this browser (story S1-E1-04).
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import {
  LANGUAGE_STORAGE_KEY,
  readDeviceLanguage,
  saveDeviceLanguage,
  startingLanguageOf,
} from './language-preference';

afterEach(() => {
  window.localStorage.clear();
  vi.restoreAllMocks();
});

describe('the language kept in this browser', () => {
  it('reads Romanian when nothing is saved (the first visit is startingLanguageOf, LANG-3)', () => {
    vi.spyOn(navigator, 'language', 'get').mockReturnValue('en-GB');

    expect(readDeviceLanguage()).toBe('ro');
  });

  it('is the language chosen last time', () => {
    saveDeviceLanguage('en');

    expect(window.localStorage.getItem(LANGUAGE_STORAGE_KEY)).toBe('en');
    expect(readDeviceLanguage()).toBe('en');
  });

  it('falls back to Romanian when the stored value is not an interface language', () => {
    window.localStorage.setItem(LANGUAGE_STORAGE_KEY, 'nl');

    expect(readDeviceLanguage()).toBe('ro');
  });

  it('falls back to Romanian, without breaking, when storage is blocked', () => {
    vi.spyOn(Storage.prototype, 'getItem').mockImplementation(() => {
      throw new Error('blocked');
    });
    vi.spyOn(Storage.prototype, 'setItem').mockImplementation(() => {
      throw new Error('blocked');
    });

    expect(readDeviceLanguage()).toBe('ro');
    expect(saveDeviceLanguage('en')).toBe(false);
  });
});

describe('the language the app starts in (LANG-3)', () => {
  it('follows the browser on a first visit to a plain address', () => {
    expect(startingLanguageOf('/', ['ro-RO', 'en'])).toBe('ro');
    expect(startingLanguageOf('/discover', ['en-US'])).toBe('en');
  });

  it('is English when the browser prefers a language the site does not offer yet', () => {
    expect(startingLanguageOf('/', ['nl-NL'])).toBe('en');
    expect(startingLanguageOf('/', ['sv-SE'], ['en', 'ro'])).toBe('en');
    expect(startingLanguageOf('/', ['sv-SE', 'ro'], ['en', 'ro'])).toBe('ro');
  });

  it('is every open language from the start, not only English and Romanian (S1-E18-27)', () => {
    expect(startingLanguageOf('/', ['de-DE', 'en'], ['en', 'ro', 'de'])).toBe('de');
    expect(startingLanguageOf('/help', ['nn-NO'], ['en', 'ro', 'nb'])).toBe('nb');
    // The page didn't bring the open languages: the browser is trusted until they are known.
    expect(startingLanguageOf('/settings', ['sv-SE'], null)).toBe('sv');
  });

  it('follows the address when it names its language', () => {
    expect(startingLanguageOf('/ro/help', ['en-GB'])).toBe('ro');
    expect(startingLanguageOf('/ro', ['en-GB'])).toBe('ro');
  });

  it('reads an older country-and-language address by the language it forwards to', () => {
    expect(startingLanguageOf('/ro/en', ['en-GB'])).toBe('en');
    expect(startingLanguageOf('/ro/en/help', ['en-GB'])).toBe('en');
    expect(startingLanguageOf('/ro/ro/help', ['en-GB'])).toBe('ro');
  });

  it('keeps the choice made in this browser over the browser language', () => {
    saveDeviceLanguage('en');
    expect(startingLanguageOf('/help', ['ro-RO'])).toBe('en');
  });

  it('opens a link that names a language in it, whatever this browser chose (S1-E18-25)', () => {
    saveDeviceLanguage('en');
    expect(startingLanguageOf('/ro/help', ['en-GB'])).toBe('ro');
    expect(startingLanguageOf('/sv', ['en-GB'], ['en', 'ro', 'sv'])).toBe('sv');
    // The page didn't bring the open languages: the address is trusted until they are known.
    expect(startingLanguageOf('/sv/help', ['en-GB'], null)).toBe('sv');
    // Reading the link is not a choice, so the saved one stays.
    expect(readDeviceLanguage()).toBe('en');
  });

  it('opens a page with one address in the language the server kept in its query (S1-E18-44)', () => {
    saveDeviceLanguage('en');
    expect(startingLanguageOf('/class?lang=ro&open-in=ro', ['en-GB'])).toBe('ro');
    expect(startingLanguageOf('/class?open-in=sv', ['en-GB'], ['en', 'ro', 'sv'])).toBe('sv');
    // A closed or unknown language gives way, and a shared link words its preview only.
    expect(startingLanguageOf('/class?open-in=sv', ['ro-RO'], ['en', 'ro'])).toBe('en');
    expect(startingLanguageOf('/class?open-in=xx', ['ro-RO'])).toBe('en');
    expect(startingLanguageOf('/class?lang=ro', ['ro-RO'])).toBe('en');
    expect(readDeviceLanguage()).toBe('en');
  });

  it('ignores a language in the address that staff have not opened', () => {
    expect(startingLanguageOf('/sv', ['ro-RO'], ['en', 'ro'])).toBe('ro');
    saveDeviceLanguage('en');
    expect(startingLanguageOf('/sv', ['ro-RO'], ['en', 'ro'])).toBe('en');
  });
});
