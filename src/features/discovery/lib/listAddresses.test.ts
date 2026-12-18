/**
 * Tests for the story list addresses (stories S1-E5-01, S1-E5-09, S1-E5-03): every list and
 * filter has an address that opens the same list again, and each list knows its own sort.
 */
import { describe, expect, it } from 'vitest';

import {
  genrePageAddress,
  moodPageAddress,
  listAddress,
  listDefaultSort,
  listFromParams,
  plainList,
  requestFromAddress,
  sortChoicesFor,
  sortFrom,
} from './listAddresses';

describe('listAddress', () => {
  it('gives each Discover shelf its own See all page', () => {
    expect(listAddress(plainList('updated'))).toBe('/discover/all/updated');
    expect(listAddress(plainList('following'))).toBe('/discover/all/following');
  });

  it('gives categories, tags and writers their own pages, with the key made safe for an address', () => {
    expect(listAddress(plainList('category', 'poetry'))).toBe('/discover/c/poetry');
    expect(listAddress(plainList('tag', 'set in Romania'))).toBe('/discover/t/set%20in%20Romania');
    expect(listAddress(plainList('writer', 'inkwolf'))).toBe('/u/inkwolf/stories');
  });

  it('carries the filters and the sort in the query string', () => {
    const address = listAddress({
      ...plainList('tag', 'familie'),
      categorySlug: 'fiction',
      completion: 'completed',
      languageCode: 'ro',
      sortOrder: 'title_az',
    });
    expect(address).toBe(
      '/discover/t/familie?category=fiction&status=completed&language=ro&sort=title_az',
    );
  });
});

describe('requestFromAddress', () => {
  it('reads back the list an address was made from', () => {
    const request = {
      ...plainList('new'),
      completion: 'ongoing' as const,
      languageCode: 'en',
      sortOrder: 'oldest' as const,
    };
    const search = new URL(listAddress(request), 'https://example.test').searchParams;
    expect(requestFromAddress('new', null, search)).toEqual(request);
  });

  it('ignores a status, sort or language it does not know', () => {
    const search = new URLSearchParams('status=paused&sort=random&language=<script>');
    expect(requestFromAddress('updated', null, search)).toEqual(plainList('updated'));
  });

  it('keeps "Any language" in the address, so the reading languages stay off (MARKETS-2c)', () => {
    const request = { ...plainList('updated'), languageCode: 'any' };
    const search = new URL(listAddress(request), 'https://example.test').searchParams;
    expect(requestFromAddress('updated', null, search).languageCode).toBe('any');
  });

  it('reads back the Rating and Length filters of a search (user story 1.8)', () => {
    const request = {
      ...plainList('search', 'sare'),
      storyRating: '16_plus' as const,
      storyLength: 'long' as const,
    };
    const address = listAddress(request);
    expect(address).toContain('rating=16_plus');
    expect(address).toContain('length=long');
    const search = new URL(address, 'https://example.test').searchParams;
    expect(requestFromAddress('search', 'sare', search)).toEqual(request);
  });

  it('reads back the Genre filter of a list (S1-E3-01)', () => {
    const request = { ...plainList('updated'), genreSlug: 'cosy_mystery' };
    const address = listAddress(request);
    expect(address).toContain('genre=cosy_mystery');
    const search = new URL(address, 'https://example.test').searchParams;
    expect(requestFromAddress('updated', null, search)).toEqual(request);
  });

  it('ignores a genre that isn’t a genre key', () => {
    const search = new URLSearchParams('genre=<b>Fantasy</b>');
    expect(requestFromAddress('updated', null, search)).toEqual(plainList('updated'));
  });

  it('reads back the Mood filter of a list (MOODS-2)', () => {
    const request = { ...plainList('updated'), moodSlug: 'sad' };
    const address = listAddress(request);
    expect(address).toContain('mood=sad');
    const search = new URL(address, 'https://example.test').searchParams;
    expect(requestFromAddress('updated', null, search)).toEqual(request);
  });

  it('ignores a mood that isn’t a mood key', () => {
    const search = new URLSearchParams('mood=Sad!');
    expect(requestFromAddress('updated', null, search)).toEqual(plainList('updated'));
  });

  it('reads back "Ratings up to" and "Leave out" of a list (user story 1.5)', () => {
    const request = {
      ...plainList('updated'),
      highestRating: '13_plus' as const,
      leftOutLabels: ['nudity', 'drugs'] as const,
    };
    const address = listAddress(request);
    expect(address).toContain('upto=13_plus');
    expect(address).toContain('without=nudity%2Cdrugs');
    const search = new URL(address, 'https://example.test').searchParams;
    expect(requestFromAddress('updated', null, search)).toEqual({
      ...request,
      leftOutLabels: ['nudity', 'drugs'],
    });
  });

  it('drops labels it does not know from "Leave out"', () => {
    const search = new URLSearchParams('without=gore,drugs');
    expect(requestFromAddress('updated', null, search).leftOutLabels).toEqual(['drugs']);
  });

  it('ignores a rating or length it does not know', () => {
    const search = new URLSearchParams('rating=21_plus&length=medium');
    expect(requestFromAddress('updated', null, search)).toEqual(plainList('updated'));
  });

  it('ignores a category filter on a category page, which is its own category', () => {
    const search = new URLSearchParams('category=poetry');
    expect(requestFromAddress('category', 'fiction', search).categorySlug).toBeNull();
  });
});

describe('listFromParams', () => {
  it('finds the list from whichever part of the address is set', () => {
    expect(listFromParams({ listKind: 'completed' })).toEqual({ kind: 'completed', key: null });
    expect(listFromParams({ categorySlug: 'poetry' })).toEqual({ kind: 'category', key: 'poetry' });
    expect(listFromParams({ tag: 'bunici' })).toEqual({ kind: 'tag', key: 'bunici' });
    // SEO-FIX-6: a genre page is the popular list, its genre fixed by the path.
    expect(listFromParams({ genreSlug: 'family_saga' })).toEqual({ kind: 'popular', key: null });
    expect(genrePageAddress('family_saga')).toBe('/discover/g/family_saga');
    // MOODS-3: a mood page is the same, for a mood.
    expect(listFromParams({ moodSlug: 'sad' })).toEqual({ kind: 'popular', key: null });
    expect(moodPageAddress('feel_good')).toBe('/discover/m/feel_good');
    expect(listFromParams({ readerHandle: 'adult_writer' })).toEqual({
      kind: 'reader_library',
      key: 'adult_writer',
    });
  });

  it('answers null for a list that does not exist', () => {
    expect(listFromParams({ listKind: 'secret' })).toBeNull();
    expect(listFromParams({ listKind: 'category' })).toBeNull();
  });
});

describe('sortFrom', () => {
  it('knows the seven sorts and nothing else', () => {
    expect(sortFrom('writer')).toBe('writer');
    expect(sortFrom('popular')).toBe('popular');
    expect(sortFrom('loudest')).toBeNull();
    expect(sortFrom(null)).toBeNull();
  });
});

describe('listDefaultSort', () => {
  it('opens most lists in popular order, like the database (S1-E5-03)', () => {
    expect(listDefaultSort('category')).toBe('popular');
    expect(listDefaultSort('tag')).toBe('popular');
    expect(listDefaultSort('popular')).toBe('popular');
    expect(listDefaultSort('rising')).toBe('popular');
  });

  it('keeps New stories newest first and Recently updated by the last chapter', () => {
    expect(listDefaultSort('new')).toBe('newest');
    expect(listDefaultSort('updated')).toBe('updated');
    expect(listDefaultSort('following')).toBe('updated');
  });
});

describe('the Popular and New and rising lists', () => {
  it('have their own See all addresses', () => {
    expect(listAddress(plainList('popular'))).toBe('/discover/all/popular');
    expect(listFromParams({ listKind: 'rising' })).toEqual({ kind: 'rising', key: null });
  });
});

describe('"Most shared this week" (IDEAS-1e)', () => {
  it('has its own See all address and opens in its own order', () => {
    expect(listAddress(plainList('shared'))).toBe('/discover/all/shared');
    expect(listFromParams({ listKind: 'shared' })).toEqual({ kind: 'shared', key: null });
    expect(listDefaultSort('shared')).toBe('shared');
  });

  it('offers its order first, and only on its own list', () => {
    expect(sortChoicesFor('shared')[0]).toBe('shared');
    expect(sortChoicesFor('popular')).not.toContain('shared');
  });
});

describe('the search list (S1-E5-04)', () => {
  it('keeps the term in ?q= on its See all page', () => {
    expect(listAddress(plainList('search', 'povești'))).toBe('/search/stories?q=pove%C8%99ti');
    expect(listFromParams({ searchTerm: 'povești' })).toEqual({ kind: 'search', key: 'povești' });
  });

  it('sorts by best match unless the reader picks another sort', () => {
    expect(listDefaultSort('search')).toBe('relevance');
    expect(sortChoicesFor('search')[0]).toBe('relevance');
  });

  it('never offers best match on another list, even from an address', () => {
    expect(sortChoicesFor('popular')).not.toContain('relevance');
    const request = requestFromAddress('new', null, new URLSearchParams('sort=relevance'));
    expect(request.sortOrder).toBeNull();
  });
});

describe('"Popular in" in the address (MARKETS-2d)', () => {
  it('keeps the country on the Popular See all page', () => {
    const request = { ...plainList('popular'), popularIn: 'SE' };
    expect(listAddress(request)).toBe('/discover/all/popular?country=SE');
    const back = requestFromAddress('popular', null, new URLSearchParams('country=SE'));
    expect(back.popularIn).toBe('SE');
  });

  it('reads "everywhere" and ignores anything else, or any other list', () => {
    expect(
      requestFromAddress('popular', null, new URLSearchParams('country=everywhere')).popularIn,
    ).toBe('everywhere');
    expect(
      requestFromAddress('popular', null, new URLSearchParams('country=se')).popularIn,
    ).toBeNull();
    expect(
      requestFromAddress('updated', null, new URLSearchParams('country=SE')).popularIn,
    ).toBeUndefined();
    expect(listAddress({ ...plainList('updated'), popularIn: 'SE' })).toBe('/discover/all/updated');
  });
});
