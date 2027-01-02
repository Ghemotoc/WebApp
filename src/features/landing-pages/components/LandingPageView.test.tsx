/**
 * Tests for LandingPageView's hero looks (bundle LANDING-FIX-1b, doc tab "Layout: one look per
 * page"): the Read page's hero holds the first chapter itself, with a Night switch for the paper,
 * and the block is not drawn a second time below it.
 * Calls: LandingPageView through renderWithProviders, with useLandingPassage mocked.
 */
import { fireEvent, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it, vi } from 'vitest';

import { useLandingPassage } from '@/features/website/hooks/useLandingPassage';
import type { LandingContent } from '@/schemas/landingPages';
import { renderWithProviders } from '@/test/renderWithProviders';

import { LandingPageView } from './LandingPageView';

vi.mock('@/features/website/hooks/useLandingPassage', () => ({ useLandingPassage: vi.fn() }));

/** The Read page, shortened: a reader hero, its first chapter and one more block. */
const content: LandingContent = {
  theme: 'plum',
  blocks: [
    {
      id: 'read-hero',
      kind: 'hero',
      showcase: 'reader',
      en: { title: 'Read on the bus.', button_label: 'Join free' },
      ro: { title: 'Citește în autobuz.', button_label: 'Înscrie-te gratuit' },
    },
    {
      id: 'read-first',
      kind: 'first_chapter',
      en: { heading: 'Read a first chapter now', button_label: 'Read chapter 1' },
      ro: { heading: 'Citește acum un prim capitol', button_label: 'Citește capitolul 1' },
    },
    {
      id: 'read-text',
      kind: 'text',
      en: { heading: 'Stories that end', body: 'Finished stories, start to end.' },
      ro: { heading: 'Povești care se termină', body: 'Povești terminate.' },
    },
  ],
};

const passage = {
  passage: 'Christmas won’t be Christmas without any presents.',
  storySlug: 'little-women',
  storyTitle: 'Little Women',
  author: 'Louisa May Alcott',
  chapterCode: 'c1',
  chapterTitle: 'Playing Pilgrims',
  choices: [],
  memberChapterId: null,
};

describe('LandingPageView hero looks', () => {
  it('draws the first chapter inside the Read hero once, with a Night switch for the paper', () => {
    vi.mocked(useLandingPassage).mockReturnValue({
      passage,
      isLoading: false,
      showAnother: vi.fn(),
    });
    renderWithProviders(
      <MemoryRouter>
        <LandingPageView
          content={content}
          language="en"
          hasEnded={false}
          pageType="landing"
          extras={{ pictures: {}, featured: null, reminder: null }}
        />
      </MemoryRouter>,
      'en',
    );
    expect(screen.getByRole('heading', { level: 1, name: /Read on the bus/ })).toBeVisible();
    // The block moved into the hero, so its heading is not drawn again below it.
    expect(screen.queryByRole('heading', { name: 'Read a first chapter now' })).toBeNull();
    expect(screen.getAllByRole('link', { name: 'Read chapter 1: Little Women' })).toHaveLength(1);
    const night = screen.getByRole('button', { name: 'Night' });
    expect(night).toHaveAttribute('aria-pressed', 'false');
    fireEvent.click(night);
    expect(night).toHaveAttribute('aria-pressed', 'true');
    expect(night.closest('[data-theme="night"]')).not.toBeNull();
    expect(screen.getByRole('heading', { level: 2, name: 'Stories that end' })).toBeVisible();
  });
});
