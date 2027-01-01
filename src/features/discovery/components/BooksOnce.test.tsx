/**
 * Component tests for a page on which a book shows once (S1-E20-05): three rows, one above the
 * other, whose lists share books. The database is a stand-in whose answers the tests hold back.
 */
import { act, screen, within } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import type { ListKind, ListedStory } from '../api/storyLists';
import { plainList } from '../lib/listAddresses';

import { BooksOnce } from './BooksOnce';
import { DiscoverShelf } from './DiscoverShelf';

/** The numbers of the books each list holds, and the answers that wait to be let go. */
const held = vi.hoisted(() => ({
  lists: {} as Record<string, number[] | 'fails'>,
  waiting: {} as Record<string, () => void>,
  asked: [] as Record<string, unknown>[],
}));

vi.mock('@/features/auth/hooks/useSession', () => ({
  useSession: () => ({ userId: null, isKnown: true }),
}));
vi.mock('@/lib/supabase', async (importOriginal) => ({
  ...(await importOriginal<typeof import('@/lib/supabase')>()),
  getSupabaseClient: () =>
    Promise.resolve({
      rpc: (_name: string, inputs: Record<string, unknown>) => {
        held.asked.push(inputs);
        const kind = String(inputs.list_kind);
        return new Promise((resolve) => {
          held.waiting[kind] = () => {
            const books = held.lists[kind] ?? [];
            resolve(
              books === 'fails'
                ? { data: null, error: { message: 'too slow' } }
                : { data: { total: books.length, stories: books.map(rowOf) }, error: null },
            );
          };
        });
      },
    }),
}));

/** One book as browse_stories() answers it, named by its number. */
function rowOf(number: number) {
  return {
    id: `00000000-0000-4000-8000-${String(number).padStart(12, '0')}`,
    slug: `book-${number}`,
    title: `Book ${number}`,
    blurb: '',
    writer: { handle: 'corbu', display_name: 'Corbu' },
    category_slug: 'fiction',
    language_code: 'en',
    completion_status: 'ongoing',
    rating: 'all_ages' satisfies ListedStory['rating'],
    cover: { kind: 'automatic', design: null, background: null, accent: null },
    chapter_count: 1,
    last_chapter_published_at: null,
  };
}

/** The numbers from one to another. */
function numbers(first: number, last: number): number[] {
  return Array.from({ length: last - first + 1 }, (_, index) => first + index);
}

/** Draws three rows; "new" has no place, as a member's own row. */
function drawPage() {
  renderWithProviders(
    <MemoryRouter>
      <BooksOnce>
        <DiscoverShelf title="First" request={plainList('popular')} place={0} />
        <DiscoverShelf title="Own" request={plainList('new')} />
        <DiscoverShelf title="Second" request={plainList('classics')} rowSize={50} place={1} />
        <DiscoverShelf title="Third" request={plainList('completed')} rowSize={50} place={2} />
      </BooksOnce>
    </MemoryRouter>,
    'en',
  );
}

/** Lets the answers of some lists go and waits until the rows have drawn them. */
async function answer(...kinds: ListKind[]) {
  await act(async () => {
    kinds.forEach((kind) => held.waiting[kind]?.());
    await vi.advanceTimersByTimeAsync(20);
  });
}

/** The books a row shows, by number, or null while the row isn't there. */
function booksIn(title: string): number[] | null {
  const row = screen.queryByRole('region', { name: title });
  if (row === null) return null;
  const links = within(row).queryAllByRole('link');
  const shown = links.map((link) => /\/s\/book-(\d+)/.exec(link.getAttribute('href') ?? '')?.[1]);
  return [...new Set(shown.filter((number) => number !== undefined).map(Number))];
}

describe('a page where a book shows once', () => {
  beforeEach(async () => {
    vi.useFakeTimers();
    held.asked = [];
    held.waiting = {};
    held.lists = {
      popular: numbers(1, 10),
      new: numbers(1, 6),
      classics: numbers(6, 16),
      completed: numbers(1, 30),
    };
    drawPage();
    await act(async () => vi.advanceTimersByTimeAsync(20));
  });
  afterEach(() => {
    vi.useRealTimers();
  });

  it('leaves out of each row what the rows above it show, and nothing out of a member’s own row', async () => {
    await answer('popular', 'new', 'classics', 'completed');
    expect(booksIn('First')).toEqual(numbers(1, 10));
    expect(booksIn('Own')).toEqual(numbers(1, 6));
    expect(booksIn('Second')).toEqual(numbers(11, 16));
    expect(booksIn('Third')).toEqual(numbers(17, 30));
  });

  it('asks for a longer row where a row may lose books', () => {
    const sizes = held.asked.map((asked) => [asked.list_kind, asked.page_size]);
    expect(sizes).toEqual([
      ['popular', 21],
      ['new', 21],
      ['classics', 50],
      ['completed', 50],
    ]);
  });

  it('keeps the way to the whole list, with its own number, when a short row lost books', async () => {
    await answer('popular', 'new', 'classics', 'completed');
    const second = screen.getByRole('region', { name: 'Second' });
    const addresses = within(second)
      .getAllByRole('link')
      .map((link) => link.getAttribute('href'));
    expect(addresses).toContain('/discover/all/classics');
    expect(within(second).getAllByText(/11/).length).toBeGreaterThan(0);
  });

  it('hides a row that has fewer than five books left', async () => {
    held.lists.classics = numbers(1, 14);
    await answer('popular', 'classics', 'completed');
    expect(booksIn('Second')).toBeNull();
    // Its four books are free for the next row.
    expect(booksIn('Third')).toEqual(numbers(11, 30));
  });

  it('waits with a row until the row above it has answered', async () => {
    await answer('classics', 'completed');
    expect(booksIn('Second') ?? []).toEqual([]);
    expect(booksIn('Third') ?? []).toEqual([]);
    await answer('popular');
    expect(booksIn('Second')).toEqual(numbers(11, 16));
    expect(booksIn('Third')).toEqual(numbers(17, 30));
  });

  it('stops waiting after two seconds, and the books then stay where they are', async () => {
    await answer('classics', 'completed');
    await act(async () => vi.advanceTimersByTimeAsync(1900));
    expect(booksIn('Second') ?? []).toEqual([]);
    await act(async () => vi.advanceTimersByTimeAsync(200));
    expect(booksIn('Second')).toEqual(numbers(6, 16));
    const third = [...numbers(1, 5), ...numbers(17, 30)];
    expect(booksIn('Third')).toEqual(third);
    await answer('popular');
    expect(booksIn('First')).toEqual(numbers(1, 10));
    expect(booksIn('Second')).toEqual(numbers(6, 16));
    expect(booksIn('Third')).toEqual(third);
  });

  it('goes on without a row that failed', async () => {
    held.lists.popular = 'fails';
    await answer('popular', 'classics', 'completed');
    await act(async () => vi.advanceTimersByTimeAsync(2000));
    expect(booksIn('Second')).toEqual(numbers(6, 16));
    expect(booksIn('Third')).toEqual([...numbers(1, 5), ...numbers(17, 30)]);
  });
});
