/**
 * Unit tests for the Cookbooks and guides shelf on Read (COOK-4e, board K06): it waits for 5
 * books, then shows the row and the genre doors that have books, each a link to its genre page.
 * The row itself is a stand-in; the test is about when the shelf shows and what the doors say.
 */
import { screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import { CookbookShelf } from './CookbookShelf';

/** What the list and the doors answer during each test. */
const state = vi.hoisted(() => ({
  total: 0,
  doors: [] as { genreSlug: string; bookCount: number }[],
}));

vi.mock('../hooks/useStoryShelf', () => ({
  useStoryShelf: () => ({ shelf: { total: state.total, stories: [], popularIn: null } }),
}));
vi.mock('../hooks/useCookbookDoors', () => ({
  useCookbookDoors: () => ({ doors: state.doors }),
}));
vi.mock('@/features/writing/hooks/useGenres', () => ({
  useGenres: () => ({
    genres: [
      { slug: 'cookery', names: { en: 'Cookery', ro: 'Bucătărie' } },
      { slug: 'crafts_and_making', names: { en: 'Crafts and making', ro: 'Meșteșuguri' } },
    ],
  }),
}));
vi.mock('./DiscoverShelf', () => ({
  DiscoverShelf: ({ title }: { title: string }) => <h2>{title}</h2>,
}));

describe('CookbookShelf', () => {
  beforeEach(() => {
    state.total = 0;
    state.doors = [];
  });

  it('shows nothing while fewer than 5 books are out', () => {
    state.total = 4;
    state.doors = [{ genreSlug: 'cookery', bookCount: 4 }];
    const { container } = renderWithProviders(
      <MemoryRouter>
        <CookbookShelf />
      </MemoryRouter>,
      'en',
    );
    expect(container).toBeEmptyDOMElement();
  });

  it('shows the row and only the doors with books, each linking to its genre page', () => {
    state.total = 6;
    state.doors = [
      { genreSlug: 'cookery', bookCount: 5 },
      { genreSlug: 'crafts_and_making', bookCount: 0 },
    ];
    renderWithProviders(
      <MemoryRouter>
        <CookbookShelf />
      </MemoryRouter>,
      'en',
    );
    expect(screen.getByRole('heading', { name: 'Cookbooks and guides' })).toBeInTheDocument();
    const doors = screen.getAllByRole('link');
    expect(doors).toHaveLength(1);
    expect(doors[0]).toHaveAttribute('href', '/discover/g/cookery');
    expect(doors[0]).toHaveTextContent('Cookery');
    expect(doors[0]).toHaveTextContent('5 books');
  });
});
