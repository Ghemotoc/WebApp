/**
 * Tests for LandingCovers (Robert, 12 Dec 2026: the classics and the Read band's covers shuffle
 * on every refresh and each one links to its book; canvas V91: the title and the writer under
 * every cover).
 */
import { screen } from '@testing-library/react';
import { createMemoryRouter, RouterProvider } from 'react-router';
import { describe, expect, it, vi } from 'vitest';

import type { ListedStory } from '@/features/discovery/api/storyLists';
import { renderWithProviders } from '@/test/renderWithProviders';

import { LandingCovers } from './LandingCovers';

/** Five stories with only the fields the covers read. */
const stories = ['one', 'two', 'three', 'four', 'five'].map(
  (slug) =>
    ({
      id: `id-${slug}`,
      slug,
      title: `Title ${slug}`,
      writer: { handle: `writer_${slug}`, displayName: `@writer_${slug}`, rank: null },
      coverKind: 'automatic',
      drawnCover: null,
    }) as unknown as ListedStory,
);

vi.mock('@/features/discovery/hooks/useStoryShelf', () => ({
  useStoryShelf: () => ({ shelf: { stories, total: stories.length } }),
}));

/** Draws the covers inside a router, as the home page does. */
function renderCovers() {
  const router = createMemoryRouter(
    [{ path: '/', element: <LandingCovers kind="classics" coverClassName="w-20" /> }],
    { initialEntries: ['/'] },
  );
  renderWithProviders(<RouterProvider router={router} />, 'en');
}

describe('LandingCovers', () => {
  it('shows three covers, each a link to its story with the title and the writer under it', () => {
    renderCovers();
    const links = screen.getAllByRole('link');
    expect(links).toHaveLength(3);
    for (const link of links) {
      const slug = link.getAttribute('href')?.replace('/s/', '') ?? '';
      expect(link).toHaveAccessibleName(`Title ${slug} @writer_${slug}`);
    }
  });

  it('picks its three from the whole first page, not always the first three', () => {
    const picked = new Set<string>();
    // Twenty page loads: a fixed pick would only ever show one, two and three.
    for (let load = 0; load < 20; load += 1) {
      const { unmount } = (() => {
        const router = createMemoryRouter(
          [{ path: '/', element: <LandingCovers kind="classics" coverClassName="w-20" /> }],
          { initialEntries: ['/'] },
        );
        return renderWithProviders(<RouterProvider router={router} />, 'en');
      })();
      for (const link of screen.getAllByRole('link')) picked.add(link.getAttribute('href') ?? '');
      unmount();
    }
    expect(picked.size).toBeGreaterThan(3);
  });
});
