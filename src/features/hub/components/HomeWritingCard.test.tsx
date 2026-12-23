/**
 * Home's Writing card with nothing in progress, and which stories "Also in drafts" names
 * (S1-E3-19).
 */
import { screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import { HomeWritingCard } from './HomeWritingCard';

const answers = vi.hoisted(() => ({
  cards: { draft: null as unknown },
  sketch: null as { title: string; words: number } | null,
  stories: [] as unknown[],
}));

vi.mock('@/features/discovery/hooks/useDiscoverCards', () => ({
  useDiscoverCards: () => ({ cards: answers.cards, isKnown: true }),
}));
vi.mock('@/features/writing/hooks/useKeptSketch', () => ({
  useKeptSketch: () => ({ sketch: answers.sketch }),
}));
vi.mock('@/features/writing/hooks/useMyStories', () => ({
  useMyStories: () => ({ stories: answers.stories, isKnown: true }),
}));
vi.mock('../hooks/useReadersWaiting', () => ({ useReadersWaiting: () => null }));

/** One of the writer's stories with its chapters' states. */
function story(slug: string, title: string, firstPublishedAt: string | null, states: string[]) {
  return {
    slug,
    title,
    firstPublishedAt,
    deletedAt: null,
    chapters: states.map((status) => ({ status })),
  };
}

describe('HomeWritingCard', () => {
  beforeEach(() => {
    answers.cards = { draft: null };
    answers.sketch = null;
    answers.stories = [];
  });

  it('with nothing in progress offers a new story', () => {
    renderWithProviders(
      <MemoryRouter>
        <HomeWritingCard />
      </MemoryRouter>,
      'en',
    );
    expect(screen.getByRole('link', { name: 'Start a story' })).toHaveAttribute(
      'href',
      '/write/new',
    );
  });

  it('with a text kept from the home page offers that text as chapter 1', () => {
    answers.sketch = { title: 'Seven lamps', words: 41 };
    renderWithProviders(
      <MemoryRouter>
        <HomeWritingCard />
      </MemoryRouter>,
      'en',
    );
    expect(screen.getByRole('heading', { name: 'Seven lamps' })).toBeInTheDocument();
    expect(screen.getByRole('link', { name: 'Make it chapter 1' })).toHaveAttribute(
      'href',
      '/write/new?from=sketch',
    );
  });

  it('names a story with a chapter in draft, never one whose chapters are out', () => {
    answers.stories = [
      story('out', 'The Lighthouse', '2026-12-01', ['published']),
      story('half', 'Room 12', '2026-12-01', ['published', 'draft']),
    ];
    renderWithProviders(
      <MemoryRouter>
        <HomeWritingCard />
      </MemoryRouter>,
      'en',
    );
    expect(screen.getByRole('link', { name: 'Room 12' })).toBeInTheDocument();
    expect(screen.getByText(/a chapter in draft/)).toBeInTheDocument();
    expect(screen.queryByText(/The Lighthouse/)).toBeNull();
  });
});
