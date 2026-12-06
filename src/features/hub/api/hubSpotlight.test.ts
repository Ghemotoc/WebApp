/**
 * Tests for api/hubSpotlight.ts: how the database's answer word and category are read (bundles GAPS-12e, NEWLOOK-3c).
 */
import { describe, expect, it } from 'vitest';

import { isInterviewLinkValid, spotlightAnswerFrom, spotlightCategoryFrom } from './hubSpotlight';

describe('spotlightAnswerFrom', () => {
  it('keeps agreed and declined as they are', () => {
    expect(spotlightAnswerFrom('agreed')).toBe('agreed');
    expect(spotlightAnswerFrom('declined')).toBe('declined');
  });

  it('treats a word it does not know as still waiting, never as agreed', () => {
    expect(spotlightAnswerFrom('waiting')).toBe('waiting');
    expect(spotlightAnswerFrom('something_new')).toBe('waiting');
  });
});

describe('spotlightCategoryFrom', () => {
  it('keeps the four categories the site has', () => {
    expect(spotlightCategoryFrom('poetry')).toBe('poetry');
    expect(spotlightCategoryFrom('nonfiction_essays')).toBe('nonfiction_essays');
  });

  it('leaves out a category it does not know, or none, instead of showing a raw slug', () => {
    expect(spotlightCategoryFrom('something_new')).toBeNull();
    expect(spotlightCategoryFrom(null)).toBeNull();
  });
});

describe('isInterviewLinkValid', () => {
  it('takes an https address, or nothing to take the link off', () => {
    expect(isInterviewLinkValid('https://example.org/interview')).toBe(true);
    expect(isInterviewLinkValid('')).toBe(true);
  });

  it('refuses a plain http address, spaces and a link over 500 characters', () => {
    expect(isInterviewLinkValid('http://example.org/interview')).toBe(false);
    expect(isInterviewLinkValid('https://example.org/an interview')).toBe(false);
    expect(isInterviewLinkValid(`https://example.org/${'a'.repeat(500)}`)).toBe(false);
  });
});
