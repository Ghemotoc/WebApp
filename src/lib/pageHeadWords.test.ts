/**
 * Tests for the search words of Search, a series and a story's shared plan (bundle FOOTER-SEO-1,
 * part 2): the SEO doc's titles, shortened by its rule (drop the extra words first, never cut the
 * work's own name), and the series' book count in each language's plural form.
 */
import { describe, expect, it } from 'vitest';

import {
  fillPageHeadWords,
  firstTitleThatFits,
  sampleAtlasPageHeadWords,
  searchPageHeadWords,
  seriesPageHeadWords,
} from './pageHeadWords';

describe('fillPageHeadWords', () => {
  it('puts each value in its place and leaves an unknown placeholder alone', () => {
    expect(fillPageHeadWords('{{a}} and {{b}}', { a: 'one' })).toBe('one and {{b}}');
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

describe('searchPageHeadWords', () => {
  it('gives Search its title with the product name and a description naming it', () => {
    const words = searchPageHeadWords('en', 'Brand');
    expect(words.title).toBe('Search free stories, poems and classics · Brand');
    expect(words.description).toContain('Search Brand for free stories');
    expect(words.heading).toBe('Search free stories, poems and classics');
  });

  it('speaks Romanian for a Romanian page', () => {
    expect(searchPageHeadWords('ro', 'Brand').title).toContain('Caută povești');
  });
});

describe('seriesPageHeadWords', () => {
  const facts = { seriesTitle: 'The Salt Mine', author: '@lia.writes', bookCount: 3 };

  it('says "free online" when the whole title fits', () => {
    expect(seriesPageHeadWords('en', facts).title).toBe(
      'The Salt Mine: a series by @lia.writes, free online',
    );
  });

  it('drops the extra words first, then keeps only the series name', () => {
    const longer = { ...facts, seriesTitle: 'The Very Long Salt Mine Chronicles' };
    expect(seriesPageHeadWords('en', longer).title).toBe(
      'The Very Long Salt Mine Chronicles: a series by @lia.writes',
    );
    const longest = { ...facts, seriesTitle: 'x'.repeat(70) };
    expect(seriesPageHeadWords('en', longest).title).toBe('x'.repeat(70));
  });

  it('counts the books in each language’s plural form', () => {
    expect(seriesPageHeadWords('en', { ...facts, bookCount: 1 }).description).toContain(
      'One book so far',
    );
    expect(seriesPageHeadWords('en', facts).description).toContain('3 books');
    expect(seriesPageHeadWords('ro', facts).description).toContain('3 cărți');
    expect(seriesPageHeadWords('ro', { ...facts, bookCount: 20 }).description).toContain(
      '20 de cărți',
    );
  });

  it('heads the page with the series name alone', () => {
    expect(seriesPageHeadWords('en', facts).heading).toBe('The Salt Mine');
  });
});

describe('sampleAtlasPageHeadWords', () => {
  it('names the story and its author, falling back to the short title', () => {
    const words = sampleAtlasPageHeadWords(
      'en',
      { title: 'Ion', author: 'Liviu Rebreanu' },
      'Brand',
    );
    expect(words.title).toBe('Ion: characters, places and story map');
    expect(words.description).toContain('in Ion by Liviu Rebreanu');
    expect(words.description).toContain('on Brand');
    const long = sampleAtlasPageHeadWords('en', { title: 'x'.repeat(30), author: 'A' }, 'Brand');
    expect(long.title).toBe(`${'x'.repeat(30)} · Story Atlas`);
  });
});
