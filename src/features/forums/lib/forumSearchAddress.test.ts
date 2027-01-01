/**
 * Tests for the forum search page's address (bundle FORUMS-1, part f; S1-E8-10) and the spaces in
 * its forum filter (FORUMS-2c).
 */
import { describe, expect, it } from 'vitest';

import type { ForumEntry } from '../api/forumIndex';

import {
  forumRadioChoices,
  forumSearchAddress,
  forumSearchFromAddress,
  spaceFilterOptions,
} from './forumSearchAddress';

describe('the forum search address', () => {
  it('leaves empty filters out of the address', () => {
    expect(forumSearchAddress({ term: ' dragoni ', forumSlug: null, authorHandle: ' ' })).toBe(
      '/forums/search?q=dragoni',
    );
  });

  it('reads back what it wrote', () => {
    const address = forumSearchAddress({
      term: 'hărți',
      forumSlug: 'worldbuilding',
      authorHandle: '@teacher',
    });
    const parameters = new URL(address, 'https://example.org').searchParams;
    expect(forumSearchFromAddress(parameters)).toEqual({
      term: 'hărți',
      forumSlug: 'worldbuilding',
      authorHandle: '@teacher',
      sort: 'best',
    });
  });

  it('keeps an order other than best match in the address (board F02)', () => {
    const address = forumSearchAddress({
      term: 'prolog',
      forumSlug: null,
      authorHandle: null,
      sort: 'newest',
    });
    expect(address).toBe('/forums/search?q=prolog&sort=newest');
    const parameters = new URL(address, 'https://example.org').searchParams;
    expect(forumSearchFromAddress(parameters).sort).toBe('newest');
  });
});

describe('the spaces in the forum filter', () => {
  const circle = { forumSlug: 'space-fantasy-writers-circle', name: 'Fantasy writers’ circle' };
  const labelFor = (name: string) => `Space: ${name}`;

  it('lists each space by name and filters by its forum', () => {
    expect(spaceFilterOptions([circle], labelFor, null)).toEqual([
      { value: 'space-fantasy-writers-circle', label: 'Space: Fantasy writers’ circle' },
    ]);
  });

  it('keeps a space from a shared link that the list doesn’t hold', () => {
    expect(spaceFilterOptions([circle], labelFor, 'space-young-poets').at(-1)).toEqual({
      value: 'space-young-poets',
      label: 'Space: young-poets',
    });
  });

  it('adds nothing for a main forum that is chosen', () => {
    expect(spaceFilterOptions([circle], labelFor, 'first-chapters')).toHaveLength(1);
  });
});

describe('the forum choices beside the results (board F02)', () => {
  /** An index entry with what the choices read. */
  function entry(slug: string, level: number, parentId: string | null): ForumEntry {
    return {
      id: slug,
      parentId,
      level,
      slug,
      position: 0,
      isPinned: true,
      accent: 'plum',
      name: `Name of ${slug}`,
      description: '',
      threadCount: 0,
      postCount: 0,
      latestActivityAt: null,
      latestPost: null,
      hasUnread: null,
      icon: 'chats-circle',
    };
  }
  const entries = [
    entry('craft', 0, null),
    entry('first-chapters', 1, 'craft'),
    entry('openings', 2, 'first-chapters'),
  ];

  it('lists Any forum, then the forums but not their categories or subforums', () => {
    expect(forumRadioChoices(entries, null, 'Any forum')).toEqual([
      { value: '', label: 'Any forum' },
      { value: 'first-chapters', label: 'Name of first-chapters' },
    ]);
  });

  it('adds a subforum that is searched now, so the choice shows', () => {
    expect(forumRadioChoices(entries, 'openings', 'Any forum').at(-1)).toEqual({
      value: 'openings',
      label: 'Name of openings',
    });
  });
});
