/** Tests for the site's name after the source edition's title (S1-E5-31, part 3; Laura, 27 Dec 2026). */
import { describe, expect, it } from 'vitest';
import { sourceTitleWithSite } from './sourceSite';

describe('sourceTitleWithSite', () => {
  it('adds the site after the title, whatever the language of the site', () => {
    expect(sourceTitleWithSite('Les Orages', 'https://fr.wikisource.org/wiki/Les_Orages')).toBe(
      'Les Orages, Wikisource',
    );
  });

  it('tells two projects on one host apart by the path', () => {
    expect(
      sourceTitleWithSite('Dhammapada', 'https://github.com/suttacentral/bilara-data/tree/x'),
    ).toBe('Dhammapada, SuttaCentral');
    expect(sourceTitleWithSite('Roman', 'https://github.com/COST-ELTeC/ELTeC-fra')).toBe(
      'Roman, ELTeC',
    );
  });

  it('leaves a title alone when it names the site already', () => {
    expect(
      sourceTitleWithSite('Wikisource, ediția 1892', 'https://ro.wikisource.org/wiki/Amintiri'),
    ).toBe('Wikisource, ediția 1892');
  });

  it('gives the bare host for a site it doesn’t know, and nothing for a broken link', () => {
    expect(sourceTitleWithSite('Poems', 'https://www.example.org/poems')).toBe(
      'Poems, example.org',
    );
    expect(sourceTitleWithSite('Poems', 'not a link')).toBe('Poems');
  });

  it('doesn’t take a look-alike host for the site', () => {
    expect(sourceTitleWithSite('Book', 'https://notwikisource.org/book')).toBe(
      'Book, notwikisource.org',
    );
  });
});
