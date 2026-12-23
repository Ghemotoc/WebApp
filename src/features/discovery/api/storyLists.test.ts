/**
 * Tests for the story lists' language filter (bundle MARKETS-2, part c; IDEA-20261109-2): the
 * lists on Discover, the genre pages and See all show the languages someone reads, a language
 * picked in the filter wins, and "Any language" turns the filter off. The database side is in
 * supabase/tests/database/358-reading-languages.test.sql. Also "Popular in" a country (MARKETS-2d;
 * database side in 359-popular-in-country.test.sql).
 *
 * Who runs it: `npm test`.
 */
import { describe, expect, it, vi } from 'vitest';

import type { AppSupabaseClient } from '@/lib/supabase';

import { plainList } from '../lib/listAddresses';

import {
  everyLanguage,
  everywhereRanking,
  fetchStoryList,
  popularInFor,
  followsReadingLanguages,
  languageFilterFor,
  languagesFirstFor,
  type ListRequest,
} from './storyLists';

describe('the language filter a list sends', () => {
  it('sends the languages someone reads on Discover’s lists, separated by commas', () => {
    expect(languageFilterFor(plainList('updated'), ['sv', 'en'])).toBe('sv,en');
  });

  it('lets a language picked in the filter win', () => {
    expect(languageFilterFor({ ...plainList('popular'), languageCode: 'ro' }, ['sv', 'en'])).toBe(
      'ro',
    );
  });

  it('turns the filter off for "Any language"', () => {
    expect(
      languageFilterFor({ ...plainList('updated'), languageCode: everyLanguage }, ['sv']),
    ).toBeNull();
  });

  it('shows every language in a library, a reading list, a writer’s page and search', () => {
    expect(followsReadingLanguages('library')).toBe(false);
    expect(followsReadingLanguages('reading_list')).toBe(false);
    expect(followsReadingLanguages('writer')).toBe(false);
    expect(followsReadingLanguages('search')).toBe(false);
    expect(languageFilterFor({ ...plainList('writer'), key: 'lia' }, ['sv'])).toBeNull();
  });

  it('asks browse_stories() for the languages someone reads', async () => {
    const rpc = vi.fn().mockResolvedValue({ data: { total: 0, stories: [] }, error: null });
    const client = { rpc } as unknown as AppSupabaseClient;
    await fetchStoryList(client, plainList('new'), {
      pageSize: 21,
      offset: 0,
      readingLanguages: ['da', 'en'],
    });
    expect(rpc).toHaveBeenCalledWith('browse_stories', {
      list_kind: 'new',
      language: 'da,en',
      page_size: 21,
      page_offset: 0,
    });
  });
});

describe("the classics put the reader's languages first (CLASSICS-ORDER)", () => {
  const picked = { languages: ['sv', 'en'], isDefault: false, interfaceLanguage: 'ro' };
  const nonePicked = { languages: ['ro', 'en'], isDefault: true, interfaceLanguage: 'ro' };

  it('a reader who picked reading languages gets those first on the classics', () => {
    expect(languagesFirstFor(plainList('classics'), picked)).toBe('sv,en');
  });

  it('a reader who picked none gets the interface language first', () => {
    expect(languagesFirstFor(plainList('classics'), nonePicked)).toBe('ro');
  });

  it('"Every language" on the classics See all keeps the reader\'s languages first', () => {
    expect(languagesFirstFor({ ...plainList('classics'), languageCode: 'any' }, picked)).toBe(
      'sv,en',
    );
  });

  it('one language picked, or a sort chosen, leaves the order alone', () => {
    expect(languagesFirstFor({ ...plainList('classics'), languageCode: 'ru' }, picked)).toBeNull();
    expect(
      languagesFirstFor({ ...plainList('classics'), sortOrder: 'title_az' }, picked),
    ).toBeNull();
  });

  it('other lists keep their own order', () => {
    expect(languagesFirstFor(plainList('popular'), picked)).toBeNull();
  });
});

describe('"Popular in" a country (MARKETS-2d)', () => {
  it('asks for a country only on the popular list, and never for "Everywhere"', () => {
    expect(popularInFor({ ...plainList('popular'), popularIn: 'SE' })).toBe('SE');
    expect(popularInFor({ ...plainList('popular'), popularIn: everywhereRanking })).toBeNull();
    expect(popularInFor({ ...plainList('updated'), popularIn: 'SE' })).toBeNull();
    expect(popularInFor({ ...plainList('popular'), popularIn: 'se' })).toBeNull();
  });

  it('sends the country and says which ranking came back', async () => {
    const rpc = vi
      .fn()
      .mockResolvedValue({ data: { total: 0, stories: [], popular_in: null }, error: null });
    const client = { rpc } as unknown as AppSupabaseClient;
    const page = await fetchStoryList(
      client,
      { ...plainList('popular'), popularIn: 'NO' },
      { pageSize: 21, offset: 0 },
    );
    expect(rpc).toHaveBeenCalledWith('browse_stories', {
      list_kind: 'popular',
      popular_in: 'NO',
      page_size: 21,
      page_offset: 0,
    });
    expect(page.popularIn).toBeNull();
  });
});

describe('the meaning of a search (SEARCH-2d)', () => {
  /** Calls fetchStoryList and answers what went to browse_stories(). */
  async function argumentsFor(request: ListRequest) {
    const rpc = vi.fn().mockResolvedValue({ data: { total: 0, stories: [] }, error: null });
    await fetchStoryList({ rpc } as unknown as AppSupabaseClient, request, {
      pageSize: 21,
      offset: 0,
    });
    return rpc.mock.calls[0]?.[1] as Record<string, unknown>;
  }

  it('sends the meaning with a search', async () => {
    const sent = await argumentsFor({ ...plainList('search'), key: 'sea', queryMeaning: '[1,2]' });
    expect(sent.query_meaning).toBe('[1,2]');
  });

  it('sends no meaning when there is none, or on any other list', async () => {
    expect(await argumentsFor({ ...plainList('search'), key: 'sea' })).not.toHaveProperty(
      'query_meaning',
    );
    const other = await argumentsFor({ ...plainList('updated'), queryMeaning: '[1,2]' });
    expect(other).not.toHaveProperty('query_meaning');
  });
});

describe('the rating filter a list sends (S1-E3-15)', () => {
  /** What went to browse_stories() for some rating filters. */
  async function ratingInputs(filters: Partial<ListRequest>) {
    const rpc = vi.fn().mockResolvedValue({ data: { total: 0, stories: [] }, error: null });
    await fetchStoryList(
      { rpc } as unknown as AppSupabaseClient,
      { ...plainList('popular'), ...filters },
      { pageSize: 21, offset: 0 },
    );
    const inputs = rpc.mock.calls[0]?.[1] as Record<string, unknown>;
    return { exactly: inputs.story_rating, upTo: inputs.highest_rating };
  }

  it.each(['all_ages', '13_plus'] as const)(
    'finds every Everyone story, whether the address says %s or its twin',
    async (rating) => {
      const everyone = { exactly: undefined, upTo: '13_plus' };
      expect(await ratingInputs({ storyRating: rating })).toEqual(everyone);
      expect(await ratingInputs({ highestRating: rating })).toEqual(everyone);
    },
  );

  it('asks for Young Adult or Adult alone, and for a list up to Young Adult', async () => {
    expect(await ratingInputs({ storyRating: '18_plus' })).toEqual({
      exactly: '18_plus',
      upTo: undefined,
    });
    expect(await ratingInputs({ highestRating: '16_plus' })).toEqual({
      exactly: undefined,
      upTo: '16_plus',
    });
  });

  it('finds nothing for Young Adult in a list up to Everyone', async () => {
    expect(await ratingInputs({ storyRating: '16_plus', highestRating: 'all_ages' })).toEqual({
      exactly: '16_plus',
      upTo: '13_plus',
    });
  });
});
