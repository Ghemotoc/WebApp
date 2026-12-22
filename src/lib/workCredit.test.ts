/**
 * Tests for a work's credit and the titles built on it (FOOTER-SEO-1, part 3).
 */
import { describe, expect, it } from 'vitest';

import englishReading from '../locales/en/reading.json';
import romanianReading from '../locales/ro/reading.json';

import { chapterPageTitle, creditName, storyPageTitle, workCredit } from './workCredit';

const english = englishReading.storyFooter;
const romanian = romanianReading.storyFooter;
const letters = { title: 'Letters', writerName: 'Ion Creangă', translatorName: 'Ana Vlad' };

describe('a work’s credit', () => {
  it('names the work, its writer and its translator', () => {
    expect(workCredit(letters, english)).toEqual({
      full: 'Letters by Ion Creangă, translated by Ana Vlad',
      short: 'Letters by Ion Creangă',
    });
    expect(workCredit(letters, romanian).full).toBe(
      'Letters de Ion Creangă, traducere de Ana Vlad',
    );
  });

  it('leaves the translator out when none is recorded', () => {
    const credit = workCredit({ ...letters, translatorName: null }, english);
    expect(credit.full).toBe('Letters by Ion Creangă');
  });

  it('keeps a title with special characters as the writer typed it', () => {
    const credit = workCredit({ ...letters, title: '$& {{writer}}' }, english);
    expect(credit.short).toBe('$& {{writer}} by Ion Creangă');
  });

  it('names a member without a pen name by @username', () => {
    expect(creditName('inkwolf', 'inkwolf')).toBe('@inkwolf');
    expect(creditName('Lia Writes', 'inkwolf')).toBe('Lia Writes');
    expect(creditName('Ion Creangă', null)).toBe('Ion Creangă');
  });
});

describe('titles built on the credit', () => {
  it('ends a story page’s title with the site’s name while it fits in 60 characters', () => {
    expect(storyPageTitle(workCredit(letters, english), 'Brand')).toBe(
      'Letters by Ion Creangă, translated by Ana Vlad · Brand',
    );
  });

  it('drops the site’s name first, then the translator, and never the title or the writer', () => {
    const longer = workCredit({ ...letters, title: 'Letters from the hill' }, english);
    expect(storyPageTitle(longer, 'Brand')).toBe(longer.full);
    const longest = workCredit({ ...letters, title: 'x'.repeat(80) }, english);
    expect(storyPageTitle(longest, 'Brand')).toBe(`${'x'.repeat(80)} by Ion Creangă`);
  });

  it('leads a chapter’s title with the chapter and drops only the translator', () => {
    const credit = workCredit(letters, english);
    expect(chapterPageTitle(credit, 'The storm')).toBe(
      'The storm · Letters by Ion Creangă, translated by Ana Vlad',
    );
    expect(chapterPageTitle(credit, 'The storm over the hill')).toBe(
      'The storm over the hill · Letters by Ion Creangă',
    );
  });
});
