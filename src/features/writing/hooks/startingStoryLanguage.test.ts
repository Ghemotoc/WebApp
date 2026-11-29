/**
 * A new story starts in the language the site is shown in, not always Romanian (tester feedback,
 * 29 Nov 2026: on the English site a new story started as Romanian).
 */
import { describe, expect, it } from 'vitest';

import { startingStoryLanguage } from './useNewStoryForm';

describe('startingStoryLanguage', () => {
  it('a writer using the site in English starts a story in English', () => {
    expect(startingStoryLanguage('en')).toBe('en');
    expect(startingStoryLanguage('en-GB')).toBe('en');
  });

  it('a writer using the site in Romanian starts a story in Romanian', () => {
    expect(startingStoryLanguage('ro')).toBe('ro');
  });

  it('falls back to Romanian when the site language is unknown', () => {
    expect(startingStoryLanguage(undefined)).toBe('ro');
    expect(startingStoryLanguage('x')).toBe('ro');
    expect(startingStoryLanguage('cimode')).toBe('ro');
  });
});
