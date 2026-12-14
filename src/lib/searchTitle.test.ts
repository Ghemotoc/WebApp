/**
 * Tests for src/lib/searchTitle.ts (bundle SEO-FIX-4): search titles of about 50 to 60 characters,
 * the page's own title first and the site's name last.
 */
import { describe, expect, it } from 'vitest';

import { fitSearchTitle, searchTitleLength } from './searchTitle';
import { searchTitleExtras } from './searchTitleWords';

describe('fitSearchTitle', () => {
  it('adds the kind of page and the site name to a short title', () => {
    const title = fitSearchTitle('Getting started', ['Help for writers and readers'], 'ghemotoc');
    expect(title).toBe('Getting started · Help for writers and readers · ghemotoc');
    expect(title.length).toBeLessThanOrEqual(searchTitleLength.longest);
  });

  it('leaves out an extra part that would push the title past 60 characters', () => {
    const title = fitSearchTitle(
      'How to keep a reader turning pages',
      ['Help for writers and readers'],
      'ghemotoc',
    );
    expect(title).toBe('How to keep a reader turning pages · ghemotoc');
  });

  it('keeps a long title whole and leaves the site name off when it would not fit', () => {
    const longTitle = 'I Marmi · Al signor Bernardino Argentino canonico del Duomo di Padova';
    expect(fitSearchTitle(longTitle, ['Pietro Aretino'], 'ghemotoc')).toBe(longTitle);
  });

  it('always names the site after a title shorter than 50 characters', () => {
    expect(fitSearchTitle('Robert', [], 'ghemotoc')).toBe('Robert · ghemotoc');
  });

  it('shows the site name alone for a page with no title of its own', () => {
    expect(fitSearchTitle('  ', ['Writing guides'], 'ghemotoc')).toBe('ghemotoc');
  });

  it('skips an extra part the title already says', () => {
    expect(fitSearchTitle('Writing guides', ['Writing guides'], 'ghemotoc')).toBe(
      'Writing guides · ghemotoc',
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
      const title = fitSearchTitle(name, searchTitleExtras(kind, language), 'ghemotoc');
      expect(title.length).toBeGreaterThanOrEqual(searchTitleLength.shortest);
      expect(title.length).toBeLessThanOrEqual(searchTitleLength.longest);
    }
  });
});

describe('the short form for categories (SEO-FIX-5)', () => {
  it('uses the full words when they fit and the short form for a long name', () => {
    const extras = searchTitleExtras('category', 'ro');
    expect(fitSearchTitle('Poezie', extras, 'ghemotoc')).toBe(
      'Poezie · De citit gratuit, capitol cu capitol · ghemotoc',
    );
    expect(fitSearchTitle('Non-ficțiune', extras, 'ghemotoc')).toBe(
      'Non-ficțiune · Gratuit, capitol cu capitol · ghemotoc',
    );
  });
});
