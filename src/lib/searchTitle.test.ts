/**
 * Tests for src/lib/searchTitle.ts (bundle SEO-FIX-4): search titles of about 50 to 60 characters,
 * the page's own title first and the site's name last.
 */
import { describe, expect, it } from 'vitest';

import { firstTitleThatFits, fitSearchTitle, searchTitleLength } from './searchTitle';
import { searchTitleExtras } from './searchTitleWords';

describe('fitSearchTitle', () => {
  it('adds the kind of page and the site name to a short title', () => {
    const title = fitSearchTitle('Getting started', ['Help for writers and readers'], 'SiteName');
    expect(title).toBe('Getting started · Help for writers and readers · SiteName');
    expect(title.length).toBeLessThanOrEqual(searchTitleLength.longest);
  });

  it('leaves out an extra part that would push the title past 60 characters', () => {
    const title = fitSearchTitle(
      'How to keep a reader turning pages',
      ['Help for writers and readers'],
      'SiteName',
    );
    expect(title).toBe('How to keep a reader turning pages · SiteName');
  });

  it('keeps a long title whole and leaves the site name off when it would not fit', () => {
    const longTitle = 'I Marmi · Al signor Bernardino Argentino canonico del Duomo di Padova';
    expect(fitSearchTitle(longTitle, ['Pietro Aretino'], 'SiteName')).toBe(longTitle);
  });

  it('always names the site after a title shorter than 50 characters', () => {
    expect(fitSearchTitle('Robert', [], 'SiteName')).toBe('Robert · SiteName');
  });

  it('shows the site name alone for a page with no title of its own', () => {
    expect(fitSearchTitle('  ', ['Writing guides'], 'SiteName')).toBe('SiteName');
  });

  it('skips an extra part the title already says', () => {
    expect(fitSearchTitle('Writing guides', ['Writing guides'], 'SiteName')).toBe(
      'Writing guides · SiteName',
    );
  });
});

describe('searchTitleExtras', () => {
  it('gives the words in Romanian for a Romanian page and in English otherwise', () => {
    expect(searchTitleExtras('help_page', 'ro')).toEqual(['Ajutor pentru scriitori și cititori']);
    expect(searchTitleExtras('help_page', 'sv')).toEqual(['Help for writers and readers']);
  });

  it('keeps every Romanian and English title for its kind within 60 characters', () => {
    // The page names the app shows today, with the longest site name in use.
    const pages = [
      ['help_home', 'Ajutor'],
      ['help_home', 'Help'],
      ['discover', 'Citește'],
      ['discover', 'Read'],
      ['forums', 'Împreună'],
      ['forums', 'Together'],
      ['guides_home', 'Ghiduri de scris'],
      ['guides_home', 'Writing guides'],
    ] as const;
    for (const [kind, name] of pages) {
      const language = /[ăâîșț]|Citește|Ajutor|Ghiduri/.test(name) ? 'ro' : 'en';
      const title = fitSearchTitle(name, searchTitleExtras(kind, language), 'SiteName');
      expect(title.length).toBeGreaterThanOrEqual(searchTitleLength.shortest);
      expect(title.length).toBeLessThanOrEqual(searchTitleLength.longest);
    }
  });
});

describe('the short form for categories (SEO-FIX-5; form words since SEARCHWORDS-1)', () => {
  it('uses the full words when they fit and the short form for a long name', () => {
    const extras = searchTitleExtras('category', 'ro');
    expect(fitSearchTitle('Poezie: poezii și versuri', extras, 'SiteName')).toBe(
      'Poezie: poezii și versuri · De citit gratuit · SiteName',
    );
    expect(fitSearchTitle('Non-ficțiune: eseuri și memorii', extras, 'SiteName')).toBe(
      'Non-ficțiune: eseuri și memorii · Gratuit · SiteName',
    );
  });

  it('never repeats words the title already holds, whatever their capitals', () => {
    expect(fitSearchTitle('Free stories', ['free stories'], 'SiteName')).toBe(
      'Free stories · SiteName',
    );
  });
});

describe('firstTitleThatFits', () => {
  it('takes the first title of 60 characters or fewer', () => {
    expect(firstTitleThatFits(['x'.repeat(61), 'short', 'shorter'])).toBe('short');
  });

  it('keeps the last one whole when none fits', () => {
    expect(firstTitleThatFits(['x'.repeat(70), 'y'.repeat(65)])).toBe('y'.repeat(65));
  });
});
