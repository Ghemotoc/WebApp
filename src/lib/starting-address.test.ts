/**
 * Tests for the address a visit starts at (S1-E18-27).
 */
import { afterEach, describe, expect, it } from 'vitest';

import { AUTH_SESSION_STORAGE_KEY } from './auth-session-key';
import { saveDeviceLanguage } from './language-preference';
import { startingPathOf } from './starting-address';

const openLanguages = ['en', 'ro', 'sv', 'de'];

afterEach(() => window.localStorage.clear());

describe('the address a visit starts at', () => {
  it('has the language in front when the app starts in another language than English', () => {
    expect(startingPathOf('/', 'de', openLanguages)).toBe('/de');
    expect(startingPathOf('/help/reporting', 'sv', openLanguages)).toBe('/sv/help/reporting');
    expect(startingPathOf('/discover', 'sv', openLanguages)).toBe('/sv/discover');
  });

  it('stays plain for English and for a page without an address of its own per language', () => {
    expect(startingPathOf('/', 'en', openLanguages)).toBeNull();
    expect(startingPathOf('/settings', 'de', openLanguages)).toBeNull();
    expect(startingPathOf('/s/a-story', 'de', openLanguages)).toBeNull();
  });

  it('stays as it is when it names a language, older addresses included', () => {
    expect(startingPathOf('/ro/help', 'ro', openLanguages)).toBeNull();
    expect(startingPathOf('/ro/ro/help', 'ro', openLanguages)).toBeNull();
  });

  it('waits for the layouts when the language is closed, or not known to be open', () => {
    expect(startingPathOf('/', 'fr', openLanguages)).toBeNull();
    expect(startingPathOf('/', 'de', null)).toBeNull();
  });

  it('keeps an app page plain for someone who chose a language or is signed in', () => {
    saveDeviceLanguage('de');
    expect(startingPathOf('/', 'de', openLanguages)).toBe('/de');
    expect(startingPathOf('/discover', 'de', openLanguages)).toBeNull();
    window.localStorage.clear();
    window.localStorage.setItem(AUTH_SESSION_STORAGE_KEY, '{}');
    expect(startingPathOf('/discover', 'de', openLanguages)).toBeNull();
  });
});
