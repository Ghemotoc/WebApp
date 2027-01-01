/**
 * Tests for a cookbook's hero button (COOK-4d, board K05 hero): a book of recipes says "Start
 * cooking" and opens its first recipe, not its prose introduction; other books keep "Start
 * reading"; Print the book is for signed-in readers only.
 */
import { screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import type { StoryPageChapter, StoryPageData } from '../api/storyPage';
import { cookbookChapter, sundayKitchen } from '../lib/cookbookFixtures';

import { StoryHeroActions } from './StoryHeroActions';

// A visitor whose session is known: no library state, the visitor's log-in links.
vi.mock('@/features/auth/hooks/useSession', () => ({
  useSession: () => ({ userId: null, isKnown: true }),
}));

/**
 * A published story with the given chapters.
 *
 * @param chapters - the chapters the page lists
 * @returns the story page's data
 */
function storyWith(chapters: StoryPageChapter[]): StoryPageData {
  return {
    id: '00000000-0000-4000-9000-000000000001',
    slug: 'the-sunday-kitchen',
    title: 'The Sunday Kitchen',
    blurb: '',
    languageCode: 'en',
    categorySlug: 'nonfiction',
    tags: [],
    completionStatus: 'ongoing',
    lastChapterNumber: null,
    nextChapter: null,
    commentsEnabled: true,
    commentsPausedUntil: null,
    coverKind: 'automatic',
    drawnCover: null,
    writer: { displayName: 'Lia', handle: 'lia.writes', bio: '', classicAuthor: null },
    firstPublishedAt: '2026-12-01T09:00:00Z',
    lastChapterPublishedAt: '2026-12-01T09:00:00Z',
    isOwner: false,
    isPublic: true,
    appOnly: false,
    unavailableHere: false,
    chapters,
    editions: [],
    edition: null,
    stats: { reads: 0, likes: 0, comments: 0, libraries: 0 },
    labels: {
      rating: 'all_ages',
      isFanFiction: false,
      isParody: false,
      dealsWithAbuseOrCoercion: false,
      contentNote: '',
      aiDisclosure: 'no_ai',
      aiUndisclosedLabelled: false,
      matureContent: false,
    },
    matureGate: null,
  } as StoryPageData;
}

/** Draws the hero's buttons in English. */
function renderActions(chapters: StoryPageChapter[]) {
  renderWithProviders(
    <MemoryRouter>
      <StoryHeroActions story={storyWith(chapters)} />
    </MemoryRouter>,
    'en',
  );
}

describe('StoryHeroActions in a cookbook', () => {
  it('says Start cooking and opens the first recipe', async () => {
    renderActions(sundayKitchen);
    const start = await screen.findByRole('link', { name: 'Start cooking' });
    expect(start).toHaveAttribute('href', '/s/the-sunday-kitchen/c2');
    expect(screen.queryByRole('button', { name: 'Print the book' })).not.toBeInTheDocument();
  });

  it('keeps Start reading from chapter one in a book without recipes', async () => {
    renderActions([cookbookChapter(1, 'Before we cook', 'prose', null)]);
    expect(await screen.findByRole('link', { name: 'Start reading' })).toHaveAttribute(
      'href',
      '/s/the-sunday-kitchen/c1',
    );
  });
});
