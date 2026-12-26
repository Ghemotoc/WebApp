/**
 * Tests for the Classics page's language chips (NEWLOOK-4e, board A18).
 */
import { describe, expect, it } from 'vitest';

import { everyLanguage } from '@/lib/storyListQuestion';

import { classicsLanguageCode, classicsLanguageFrom } from './classicsLanguage';

describe('classicsLanguageFrom', () => {
  it('opens on the chip the address names', () => {
    expect(classicsLanguageFrom('world', 'ro')).toBe('world');
    expect(classicsLanguageFrom('en', 'ro')).toBe('en');
  });

  it('opens on Romanian classics for a Romanian interface when the address names none', () => {
    expect(classicsLanguageFrom(null, 'ro')).toBe('ro');
  });

  it('opens on English classics for any other interface or an unknown chip', () => {
    expect(classicsLanguageFrom(null, 'en')).toBe('en');
    expect(classicsLanguageFrom('fr', 'sv')).toBe('en');
  });
});

describe('classicsLanguageCode', () => {
  it('filters Romanian and English by their codes and World by none', () => {
    expect(classicsLanguageCode('ro')).toBe('ro');
    expect(classicsLanguageCode('en')).toBe('en');
    expect(classicsLanguageCode('world')).toBe(everyLanguage);
  });
});
