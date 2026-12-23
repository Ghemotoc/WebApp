/**
 * Tests for the blocks S1-E11-94 added to the product pages: the passage to try the reader with, the
 * classics in their languages, the two story rows and two pictures for a card.
 * Calls: LandingPageView through renderWithProviders, so the lazy chunks load as for a visitor.
 */
import { configure, fireEvent, screen, within } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it, vi } from 'vitest';

import type { LandingBlock } from '@/schemas/landingPages';
import { renderWithProviders } from '@/test/renderWithProviders';

import { LandingPageView } from '../LandingPageView';

// The blocks load as separate files; on a busy machine that takes longer than the usual second.
configure({ asyncUtilTimeout: 5000 });

// The rows are the site's own shelves, tested where they live; here only their titles matter.
vi.mock('@/features/website/components/HomeShelves', () => ({
  TrendingShelf: ({ title }: { title?: string }) => <h2>{title}</h2>,
  CompletedShelf: ({ title }: { title?: string }) => <h2>{title}</h2>,
}));

/** One block with the same words in both languages. */
function block(kind: LandingBlock['kind'], words: Record<string, string>, shared = {}) {
  return {
    id: `read-${kind}`,
    kind,
    ...shared,
    en: words,
    ro: words,
  } satisfies LandingBlock;
}

/** The page's blocks, shortened. */
const blocks: LandingBlock[] = [
  block(
    'hero',
    { title: 'Read stories online', button_label: 'Start reading' },
    { showcase: 'tool', tint: 'sky', link: '/discover', button_direct: true },
  ),
  block('try_reader', {
    heading: 'Marley’s Ghost',
    passage_lines: 'Marley was dead.\nNo doubt about that.\nThe register was signed.',
    note: 'Press a line to move the bookmark.',
    link_label: 'Read chapter 1',
    chapter_path: '/s/a-christmas-carol/abc123',
  }),
  block('trending_row', { heading: 'Trending here' }),
  block(
    'classics_languages',
    {
      heading: 'Classics in their languages',
      link_label: 'Explore classics',
      classic_lines:
        'en | English | Marley was dead, to begin with. | A Christmas Carol\nfr | Français | Pendant la guerre. | De la Terre à la Lune | open',
    },
    { link: '/classics', tint: 'yellow' },
  ),
  block('picture_cards', {
    heading: 'Short ride',
    cards: [
      'Moods | Pick one. | tags | Sad ; Cozy | green',
      'Night | By the clock. | clock | 22:00 ; until 07:00 | sky',
    ].join('\n'),
  }),
  block('completed_row', { heading: 'Completed here' }),
];

/** Draws the page as a visitor sees it. */
function drawPage() {
  return renderWithProviders(
    <MemoryRouter>
      <LandingPageView
        content={{ theme: 'plum', blocks }}
        language="en"
        hasEnded={false}
        pageType="information"
        extras={{ pictures: {}, featured: null, reminder: null }}
      />
    </MemoryRouter>,
    'en',
  );
}

describe('the Read page', () => {
  it('moves the bookmark to the pressed line', async () => {
    drawPage();
    const passage = within(await screen.findByRole('region', { name: 'Marley’s Ghost' }));
    const third = passage.getByRole('button', { name: 'The register was signed.' });
    expect(third).toHaveAttribute('aria-pressed', 'true');
    fireEvent.click(passage.getByRole('button', { name: 'Marley was dead.' }));
    expect(third).toHaveAttribute('aria-pressed', 'false');
    expect(passage.getByRole('button', { name: 'Marley was dead.' })).toHaveAttribute(
      'aria-pressed',
      'true',
    );
    expect(passage.getByRole('link', { name: 'Read chapter 1' })).toHaveAttribute(
      'href',
      '/s/a-christmas-carol/abc123',
    );
  });

  it('draws the passage as the reader does, and saves nothing', async () => {
    drawPage();
    const box = await screen.findByRole('region', { name: 'Marley’s Ghost' });
    const passage = within(box);
    const lines = passage.getByRole('group', { name: 'Marley’s Ghost' });
    const sizeBefore = parseFloat(lines.style.fontSize);
    fireEvent.click(passage.getByRole('radio', { name: 'Black' }));
    expect(box).toHaveAttribute('data-theme', 'night');
    fireEvent.click(passage.getByRole('radio', { name: 'OpenDyslexic' }));
    expect(lines.style.fontFamily).toContain('--font-dyslexia');
    fireEvent.click(passage.getByRole('button', { name: 'Smaller text' }));
    expect(parseFloat(lines.style.fontSize)).toBe(sizeBefore - 1);
    expect(JSON.stringify(localStorage)).not.toContain('dyslexia');
  });

  it('opens on the marked classic and shows another language on a press', async () => {
    drawPage();
    const band = within(await screen.findByRole('region', { name: /Classics in/ }));
    expect(band.getByRole('tabpanel')).toHaveAttribute('lang', 'fr');
    fireEvent.click(band.getByRole('tab', { name: 'English' }));
    expect(band.getByRole('tabpanel')).toHaveAttribute('lang', 'en');
    expect(band.getByText('A Christmas Carol')).toBeVisible();
    expect(band.getByRole('link', { name: 'Explore classics' })).toHaveAttribute(
      'href',
      '/classics',
    );
  });

  it('names the two rows with the page’s own titles, and draws the moods and the clock', async () => {
    drawPage();
    expect(await screen.findByRole('heading', { name: 'Trending here' })).toBeVisible();
    expect(screen.getByRole('heading', { name: 'Completed here' })).toBeVisible();
    expect(screen.getByText('Cozy')).toBeVisible();
    expect(screen.getByText('22:00')).toBeVisible();
    expect(screen.getByText('until 07:00')).toBeVisible();
  });
});
