/**
 * Unit tests for what a landing page is asked for with and which language it is shown in
 * (story S1-E18-21).
 */
import { describe, expect, it } from 'vitest';

import { landingLanguageShown, landingPageArguments } from './landingPageRead';

describe('landing page languages', () => {
  it('Romanian and English readers ask the same question; any other names its language', () => {
    expect(landingPageArguments('about', 'en')).toEqual({ page_slug: 'about' });
    expect(landingPageArguments('about', 'ro')).toEqual({ page_slug: 'about' });
    expect(landingPageArguments('about', 'sv')).toEqual({
      page_slug: 'about',
      wanted_language: 'sv',
    });
  });

  it('a reader gets their language when the page has it, and English otherwise', () => {
    expect(landingLanguageShown(['en', 'ro', 'sv'], 'sv')).toBe('sv');
    expect(landingLanguageShown(['en', 'ro'], 'sv')).toBe('en');
    expect(landingLanguageShown(['en', 'ro'], 'ro')).toBe('ro');
  });

  it('an answer without its languages has Romanian and English', () => {
    expect(landingLanguageShown(undefined, 'ro')).toBe('ro');
    expect(landingLanguageShown(undefined, 'sv')).toBe('en');
  });
});
