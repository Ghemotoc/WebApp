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
    expect(startingLanguageOf('/', ['fr-FR'])).toBe('en');
    expect(startingLanguageOf('/', ['sv-SE'])).toBe('en');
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

  it('keeps the choice made in this browser over the address and the browser', () => {
    saveDeviceLanguage('en');
    expect(startingLanguageOf('/ro/help', ['ro-RO'])).toBe('en');
  });
});
