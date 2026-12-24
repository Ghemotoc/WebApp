/**
 * Unit tests for a shelf's stories (S1-E5-24): a public row with fewer than five stories in the
 * reader's languages is read again in every language, theirs first; every other list is read once.
 * The database is a stand-in that notes what it was asked.
 */
import { screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import type { ListRequest, ListedStory } from '../api/storyLists';
import { DiscoverShelf } from '../components/DiscoverShelf';
import { plainList } from '../lib/listAddresses';

/** How many stories the stand-in holds: in the reader's language, and in every language. */
const held = vi.hoisted(() => ({ own: 0, every: 0, asked: [] as Record<string, unknown>[] }));

vi.mock('@/features/auth/hooks/useSession', () => ({
  useSession: () => ({ userId: null, isKnown: true }),
}));
vi.mock('@/lib/supabase', async (importOriginal) => ({
  ...(await importOriginal<typeof import('@/lib/supabase')>()),
  getSupabaseClient: () =>
    Promise.resolve({
      rpc: (_name: string, inputs: Record<string, unknown>) => {
        held.asked.push(inputs);
        const total = inputs.language === undefined ? held.every : held.own;
        return Promise.resolve({ data: { total, stories: rowsOf(total) }, error: null });
      },
    }),
}));

/** Rows as browse_stories() answers them, named "Story 1" and so on. */
function rowsOf(count: number) {
  return Array.from({ length: Math.min(count, 21) }, (_, index) => ({
    id: `00000000-0000-4000-8000-0000000001${String(index).padStart(2, '0')}`,
    slug: `story-${index + 1}`,
    title: `Story ${index + 1}`,
    blurb: '',
    writer: { handle: 'corbu', display_name: 'Corbu' },
    category_slug: 'fiction',
    language_code: 'ro',
    completion_status: 'ongoing',
    rating: 'all_ages' satisfies ListedStory['rating'],
    cover: { kind: 'automatic', design: null, background: null, accent: null },
    chapter_count: 1,
    last_chapter_published_at: null,
  }));
}

/** Draws a Romanian visitor's row of one list. */
function drawShelf(request: ListRequest, toolbar?: string) {
  renderWithProviders(
    <MemoryRouter>
      <DiscoverShelf title="Popular this week" request={request} toolbar={toolbar} />
      <p>End of the page</p>
    </MemoryRouter>,
    'ro',
  );
}

describe('a public shelf (S1-E5-24)', () => {
  beforeEach(() => {
    held.asked = [];
  });

  it('with one story in the page’s language fills up with other languages, the page’s first', async () => {
    held.own = 1;
    held.every = 30;
    drawShelf(plainList('trending'));
    expect(await screen.findByRole('link', { name: /Story 5/ })).toBeInTheDocument();
    expect(held.asked).toEqual([
      { list_kind: 'trending', language: 'ro', page_size: 21, page_offset: 0 },
      { list_kind: 'trending', languages_first: 'ro', page_size: 21, page_offset: 0 },
    ]);
    // The page behind the row shows every language too, so its count is the row's.
    const addresses = screen.getAllByRole('link').map((link) => link.getAttribute('href'));
    expect(addresses).toContain('/discover/all/popular?language=any');
  });

  it('with five stories in the page’s language is read once and shows only that language', async () => {
    held.own = 5;
    held.every = 30;
    drawShelf(plainList('trending'));
    expect(await screen.findByRole('link', { name: /Story 5/ })).toBeInTheDocument();
    expect(held.asked).toHaveLength(1);
  });

  it('with fewer than five stories in any language doesn’t show', async () => {
    held.own = 1;
    held.every = 4;
    drawShelf(plainList('trending'));
    await vi.waitFor(() => expect(held.asked).toHaveLength(2));
    await vi.waitFor(() => expect(screen.queryByText('Popular this week')).not.toBeInTheDocument());
    expect(screen.queryByRole('link', { name: /Story 1/ })).not.toBeInTheDocument();
  });

  it('with genre chips stays, so another genre can be picked', async () => {
    held.own = 1;
    held.every = 1;
    drawShelf(plainList('trending'), 'Genre chips');
    expect(await screen.findByRole('link', { name: /Story 1/ })).toBeInTheDocument();
    expect(screen.getByText('Genre chips')).toBeInTheDocument();
  });
});

describe('a shelf that keeps its one story', () => {
  const ownRows: [string, ListRequest][] = [
    ['the writers a member follows', plainList('following')],
    ['stories picked for a member', plainList('picked')],
    ['a genre page', { ...plainList('popular'), genreSlug: 'horror' }],
    ['a language somebody picked', { ...plainList('popular'), languageCode: 'ro' }],
  ];
  it.each(ownRows)('%s', async (_name, request) => {
    held.asked = [];
    held.own = 1;
    held.every = 1;
    drawShelf(request);
    expect(await screen.findByRole('link', { name: /Story 1/ })).toBeInTheDocument();
    expect(held.asked).toHaveLength(1);
  });
});
