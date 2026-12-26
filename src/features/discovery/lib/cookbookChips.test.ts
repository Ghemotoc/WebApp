/**
 * Tests for the cookbook chips (COOK-4e, board K06b): reading them from the address, switching
 * one, and which genre pages carry them.
 */
import { describe, expect, it, vi } from 'vitest';

import type { AppSupabaseClient } from '@/lib/supabase';

import { toCookbookDoors } from '../api/cookbookDoors';
import { fetchStoryList, toListedStory, type ListedStoryRow } from '../api/storyLists';

import { readCardLines } from './readCardLines';
import {
  cookbookChipsFrom,
  cookbookListOf,
  isCookbookGenre,
  listSearchOf,
  toggledCookbookChip,
  withCookbookChips,
} from './cookbookChips';
import { listAddress, plainList, requestFromAddress } from './listAddresses';

describe('the cookbook chips in the address', () => {
  it('keeps only known chips, in the board order', () => {
    expect(cookbookChipsFrom('quick,recipes,cheap')).toEqual(['recipes', 'quick']);
    expect(cookbookChipsFrom(null)).toEqual([]);
    expect(cookbookChipsFrom('')).toEqual([]);
  });

  it('switches a chip on and off', () => {
    expect(toggledCookbookChip(['quick'], 'recipes')).toEqual(['recipes', 'quick']);
    expect(toggledCookbookChip(['recipes', 'quick'], 'recipes')).toEqual(['quick']);
  });

  it('writes the chips into a genre page address and reads them back', () => {
    const genrePage = { ...plainList('popular'), genreSlug: 'cookery' };
    const search = listSearchOf({ ...genrePage, cookbookChips: ['how_to', 'vegetarian'] });
    expect(search.toString()).toBe('genre=cookery&cook=how_to%2Cvegetarian');
    const request = withCookbookChips(requestFromAddress('popular', null, search), search);
    expect(request.cookbookChips).toEqual(['how_to', 'vegetarian']);
  });

  it('ignores the chips on any other genre page, so its request stays the same', () => {
    const search = new URLSearchParams('genre=fantasy&cook=recipes');
    const request = requestFromAddress('popular', null, search);
    expect(withCookbookChips(request, search)).toBe(request);
  });

  it('opens the shelf on its own See all page', () => {
    expect(listAddress(plainList('cookbooks'))).toBe('/discover/all/cookbooks');
  });
});

describe('the genre pages that carry the chips', () => {
  it('are the four door genres only', () => {
    expect(isCookbookGenre('cookery')).toBe(true);
    expect(isCookbookGenre('food_writing')).toBe(true);
    expect(isCookbookGenre('fantasy')).toBe(false);
    expect(isCookbookGenre(null)).toBe(false);
  });
});

describe('the genre doors under the shelf', () => {
  it('come in the board order, with 0 for a genre the answer leaves out', () => {
    expect(toCookbookDoors({ cookery: 6, food_writing: 'x' })).toEqual([
      { genreSlug: 'cookery', bookCount: 6 },
      { genreSlug: 'crafts_and_making', bookCount: 0 },
      { genreSlug: 'home_and_garden', bookCount: 0 },
      { genreSlug: 'food_writing', bookCount: 0 },
    ]);
    expect(toCookbookDoors(null).every((door) => door.bookCount === 0)).toBe(true);
  });
});

describe('the list a cookery genre page reads (COOK-4e)', () => {
  /** Calls fetchStoryList with the chips counted and answers what went to browse_stories(). */
  async function argumentsFor(request: Parameters<typeof cookbookListOf>[0]) {
    const rpc = vi.fn().mockResolvedValue({ data: { total: 0, stories: [] }, error: null });
    await fetchStoryList({ rpc } as unknown as AppSupabaseClient, cookbookListOf(request), {
      pageSize: 21,
      offset: 0,
      reader: { languages: ['ro'], isDefault: true, interfaceLanguage: 'ro' },
    });
    return rpc.mock.calls[0]?.[1] as Record<string, unknown>;
  }

  it('reads the cookbooks list with the chips as its key and keeps the genre', async () => {
    const sent = await argumentsFor({
      ...plainList('popular'),
      genreSlug: 'cookery',
      popularIn: 'RO',
      cookbookChips: ['recipes', 'quick'],
    });
    expect(sent.list_kind).toBe('cookbooks');
    expect(sent.list_key).toBe('recipes,quick');
    expect(sent.genre_slug).toBe('cookery');
    expect(sent).not.toHaveProperty('popular_in');
    // The cookbooks list follows the reader's languages, like the genre page it stands in for.
    expect(sent.language).toBe('ro');
  });

  it('stays the genre page when no chip is on', async () => {
    const sent = await argumentsFor({ ...plainList('popular'), cookbookChips: [] });
    expect(sent.list_kind).toBe('popular');
    expect(sent).not.toHaveProperty('list_key');
  });
});

describe('a cookbook card says Cookbook or How-to (COOK-4e)', () => {
  /** A row as browse_stories('cookbooks') writes it, with the kind word given. */
  function rowWith(word: string | null): ListedStoryRow {
    return {
      id: 'b1',
      slug: 'the-sunday-kitchen',
      title: 'The Sunday Kitchen',
      blurb: '',
      writer: { handle: 'mara.cooks', display_name: 'mara.cooks' },
      category_slug: 'nonfiction',
      language_code: 'en',
      completion_status: 'ongoing',
      rating: 'all_ages',
      cover: { kind: 'automatic', design: null, background: null, accent: null },
      chapter_count: 3,
      last_chapter_published_at: null,
      cookbook_kind: word,
    };
  }
  /** The card's second line, with the key standing in for the words. */
  function secondLineFor(word: string | null) {
    const t = ((key: string) => key) as unknown as Parameters<typeof readCardLines>[2];
    return readCardLines(toListedStory(rowWith(word)), 'cookbook', t, 'en').secondLine;
  }

  it('reads recipes and steps, and draws nothing for any other word', () => {
    expect(secondLineFor('recipes')).toBe('card.cookbookKind.recipes');
    expect(secondLineFor('steps')).toBe('card.cookbookKind.steps');
    expect(secondLineFor('soups')).toBeUndefined();
    expect(secondLineFor(null)).toBeUndefined();
  });
});
