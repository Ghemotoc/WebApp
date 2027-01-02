/**
 * Tests for FirstChapterBlock (bundle LANDING-CTA, board A10e): a random first chapter a visitor
 * can open without an account, "Another one" for a different story, and plain words while it
 * loads or when none fits.
 * Calls: FirstChapterBlock through renderWithProviders, with useLandingPassage mocked.
 */
import { fireEvent, screen } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';

import { useLandingPassage } from '@/features/website/hooks/useLandingPassage';
import type { LandingBlock } from '@/schemas/landingPages';
import { renderWithProviders } from '@/test/renderWithProviders';

import { FirstChapterBlock } from './FirstChapterBlock';

vi.mock('@/features/website/hooks/useLandingPassage', () => ({ useLandingPassage: vi.fn() }));

/** The block as the Read page seeds it, shortened. */
const block: LandingBlock = {
  id: 'read-first',
  kind: 'first_chapter',
  en: { heading: 'Read a first chapter now', button_label: 'Read chapter 1' },
  ro: { heading: 'Citește acum un prim capitol', button_label: 'Citește capitolul 1' },
};

/** One passage from a classic. */
const passage = {
  passage: 'Christmas won’t be Christmas without any presents.',
  storySlug: 'little-women',
  storyTitle: 'Little Women',
  author: 'Louisa May Alcott',
  chapterCode: 'c1',
  chapterTitle: 'Playing Pilgrims',
  // No guess on this block (HERO-1's choices only play on the home page's hero).
  choices: [],
  memberChapterId: null,
};

describe('FirstChapterBlock', () => {
  it('links the passage to its whole first chapter and asks for another on "Another one"', () => {
    const showAnother = vi.fn();
    vi.mocked(useLandingPassage).mockReturnValue({ passage, isLoading: false, showAnother });
    renderWithProviders(<FirstChapterBlock block={block} language="en" />, 'en');
    expect(
      screen.getByRole('heading', { level: 2, name: 'Read a first chapter now' }),
    ).toBeVisible();
    expect(screen.getByRole('link', { name: 'Read chapter 1: Little Women' })).toHaveAttribute(
      'href',
      '/s/little-women/c1',
    );
    fireEvent.click(screen.getByRole('button', { name: 'Another one' }));
    expect(showAnother).toHaveBeenCalledOnce();
  });

  it('asks for a passage in the page’s language', () => {
    vi.mocked(useLandingPassage).mockReturnValue({
      passage,
      isLoading: false,
      showAnother: vi.fn(),
    });
    renderWithProviders(<FirstChapterBlock block={block} language="ro" />, 'ro');
    expect(useLandingPassage).toHaveBeenCalledWith('ro', 'opening');
    expect(screen.getByRole('button', { name: 'Altul' })).toBeVisible();
  });

  it('says so while it loads and when no chapter fits', () => {
    vi.mocked(useLandingPassage).mockReturnValue({
      passage: null,
      isLoading: true,
      showAnother: vi.fn(),
    });
    const { unmount } = renderWithProviders(
      <FirstChapterBlock block={block} language="en" />,
      'en',
    );
    expect(screen.getByRole('status')).toHaveTextContent('Finding a first chapter…');
    unmount();
    vi.mocked(useLandingPassage).mockReturnValue({
      passage: null,
      isLoading: false,
      showAnother: vi.fn(),
    });
    renderWithProviders(<FirstChapterBlock block={block} language="en" />, 'en');
    expect(screen.getByRole('status')).toHaveTextContent('No first chapter to show right now.');
  });
});
