/**
 * Tests for Discover's Popular row in a country with few ranked stories (S1-E20-02, board
 * R4-SmallNumbers): the overall ranking shows and no line explains it.
 *
 * Who runs it: `npm test`. What it calls: PopularShelf, with its data and its row replaced.
 */
import { fireEvent, screen } from '@testing-library/react';
import type { ReactNode } from 'react';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import { PopularShelf } from './PopularShelf';

/** The country the database ranked by; null when it fell back to the overall ranking. */
const ranked = vi.hoisted(() => ({ by: null as string | null }));

vi.mock('../hooks/usePopularIn', () => ({ useStartingPopularIn: () => 'SE' }));
vi.mock('../hooks/useStoryShelf', () => ({
  useStoryShelf: () => ({ shelf: { stories: [], total: 0, popularIn: ranked.by } }),
}));
vi.mock('./DiscoverShelf', () => ({
  DiscoverShelf: ({ title, headerAction }: { title: string; headerAction?: ReactNode }) => (
    <section>
      <h2>{title}</h2>
      {headerAction}
    </section>
  ),
}));
vi.mock('./PopularInSelect', () => ({
  PopularInSelect: ({ onChange }: { onChange: (country: string) => void }) => (
    <button onClick={() => onChange('NO')}>Popular in</button>
  ),
}));

describe('the Popular row', () => {
  beforeEach(() => {
    ranked.by = 'SE';
  });

  it('has the drop-down in a country with enough ranked stories', () => {
    renderWithProviders(<PopularShelf />, 'en');
    expect(screen.getByRole('button', { name: 'Popular in' })).toBeInTheDocument();
  });

  it('has no drop-down and no explanation where the country has too few', () => {
    ranked.by = null;
    const { container } = renderWithProviders(<PopularShelf />, 'en');
    expect(screen.getByRole('heading', { name: 'Popular' })).toBeInTheDocument();
    expect(screen.queryByRole('button')).not.toBeInTheDocument();
    expect(container.querySelector('p')).toBeNull();
  });

  it('keeps the drop-down after the reader picked a country, so they can change it back', () => {
    renderWithProviders(<PopularShelf />, 'en');
    ranked.by = null;
    fireEvent.click(screen.getByRole('button', { name: 'Popular in' }));
    expect(screen.getByRole('button', { name: 'Popular in' })).toBeInTheDocument();
  });
});
