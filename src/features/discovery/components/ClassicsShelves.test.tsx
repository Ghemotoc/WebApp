/**
 * Component tests for the shelves of the Classics page (S1-E20-12): a book stands on one shelf only,
 * and the link to a whole list keeps its own number. The database is a stand-in.
 */
import { screen, within } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import { ClassicsShelves } from './ClassicsShelves';

/** What the page asked the database for. */
const held = vi.hoisted(() => ({ asked: [] as Record<string, unknown>[] }));

vi.mock('@/features/auth/hooks/useSession', () => ({
  useSession: () => ({ userId: null, isKnown: true }),
}));
vi.mock('@/features/ads/components/PageAdSlot', () => ({ PageAdSlot: () => null }));
vi.mock('@/lib/supabase', async (importOriginal) => ({
  ...(await importOriginal<typeof import('@/lib/supabase')>()),
  getSupabaseClient: () =>
    Promise.resolve({
      rpc: (_name: string, inputs: Record<string, unknown>) => {
        held.asked.push(inputs);
        return Promise.resolve({ data: listFor(inputs), error: null });
      },
    }),
}));

/** One classic as browse_stories() answers it, named by its number. */
function classic(number: number) {
  return {
    id: `00000000-0000-4000-8000-${String(number).padStart(12, '0')}`,
    slug: `book-${number}`,
    title: `Book ${number}`,
    blurb: '',
    writer: { handle: 'clasice', display_name: 'Classics' },
    category_slug: 'fiction',
    language_code: 'en',
    completion_status: 'completed',
    rating: 'all_ages',
    cover: { kind: 'automatic', design: null, background: null, accent: null },
    chapter_count: 1,
    last_chapter_published_at: null,
  };
}

/** The first and last book of each list: every list shares books with the one above it. */
function listFor(inputs: Record<string, unknown>) {
  const ranges: Record<string, [number, number]> = { poetry: [6, 16], plays: [11, 24] };
  const [first, last] =
    inputs.story_length === 'short'
      ? [1, 32]
      : (ranges[String(inputs.category_slug)] ?? ([1, 10] as const));
  const stories = Array.from({ length: last - first + 1 }, (_, index) => classic(first + index));
  return { total: stories.length, stories };
}

/** The books a shelf shows, by number. */
async function booksIn(title: string): Promise<number[]> {
  const shelf = await screen.findByRole('region', { name: title });
  const numbers = within(shelf)
    .queryAllByRole('link')
    .map((link) => /\/s\/book-(\d+)/.exec(link.getAttribute('href') ?? '')?.[1])
    .filter((number) => number !== undefined);
  return [...new Set(numbers.map(Number))];
}

/** The numbers from one to another. */
function numbers(first: number, last: number): number[] {
  return Array.from({ length: last - first + 1 }, (_, index) => first + index);
}

describe('the shelves of the Classics page', () => {
  beforeEach(() => {
    held.asked = [];
    renderWithProviders(
      <MemoryRouter>
        <ClassicsShelves choice="en" onChoose={vi.fn()} />
      </MemoryRouter>,
      'en',
    );
  });

  it('show a book once', async () => {
    expect(await booksIn('English classics')).toEqual(numbers(1, 10));
    expect(await booksIn('Poems')).toEqual(numbers(11, 16));
    expect(await booksIn('Plays')).toEqual(numbers(17, 24));
    expect(await booksIn('Short and complete')).toEqual(numbers(25, 32));
  });

  it('keep the number of every book in the link to a whole list', async () => {
    const poems = await screen.findByRole('region', { name: 'Poems' });
    // The link beside the heading and the last card of the row.
    const wholeList = within(poems).getAllByRole('link', { name: /^View.*11/ });
    expect(wholeList).not.toHaveLength(0);
    wholeList.forEach((link) => {
      expect(link).toHaveAttribute('href', expect.stringContaining('poetry'));
    });
  });

  it('ask for more books where a shelf may lose some', async () => {
    await booksIn('Short and complete');
    expect(held.asked.map((asked) => asked.page_size)).toEqual([21, 50, 50, 50]);
  });
});
