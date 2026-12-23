/**
 * Tests for the blocks S1-E11-93 added to the product pages: the editor in the hero, the Story
 * Atlas's map with a sample story, the picture cards' new pictures and the closing band's picture.
 * Calls: LandingPageView through renderWithProviders, so the lazy chunks load as for a visitor.
 */
import { fireEvent, screen, within } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it } from 'vitest';

import type { LandingBlock } from '@/schemas/landingPages';
import { renderWithProviders } from '@/test/renderWithProviders';

import { LandingPageView } from '../LandingPageView';

/** One block with the same words in both languages. */
function block(kind: LandingBlock['kind'], words: Record<string, string>, shared = {}) {
  return { id: `write-${kind}`, kind, ...shared, en: words, ro: words } satisfies LandingBlock;
}

/** The page's blocks, shortened. */
const blocks: LandingBlock[] = [
  block(
    'hero',
    { title: 'Write stories online', note: 'Nothing is saved.', button_label: 'Join free' },
    { showcase: 'tool', tint: 'yellow', link: '/write/new' },
  ),
  block('try_editor', { heading: 'Try the editor', button_label: 'Keep it: join free' }),
  block(
    'atlas_map',
    {
      heading: 'Keep track of every character',
      link_label: 'See the Story Atlas',
      areas: 'Characters | 2\nRelationships | 1',
      people: 'Mara Rus | protagonist | protagonist\nTeo Stan | best friend',
      ties: 'Mara Rus | friend_of | Teo Stan',
    },
    { link: '/help/how-to-story-atlas' },
  ),
  block('picture_cards', {
    heading: 'What you get',
    cards: [
      'One profile | One pen name. | cover | The Salt Mine Choir | sky',
      'Readers come back | Each new chapter. | message | Chapter 2 is out ; The Salt Mine Choir',
      'Nothing gets lost | On every device. | devices | Saved ; Saved ; Saved',
      'Every right | No selling. | byline | Written by ; you',
    ].join('\n'),
  }),
  block('closing', { heading: 'Post chapter one' }, { closing_picture: 'paper' }),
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

describe('the Write page', () => {
  it('opens with the editor in the hero, and another layout changes it', async () => {
    drawPage();
    const editor = await screen.findByRole('region', { name: 'Try the editor' });
    expect(within(editor).getByPlaceholderText('Chapter title')).toBeVisible();
    fireEvent.click(within(editor).getByRole('radio', { name: 'Recipe' }));
    expect(within(editor).getByPlaceholderText('Dish name')).toBeVisible();
    expect(within(editor).getByRole('link', { name: 'Keep it: join free' })).toHaveAttribute(
      'href',
      '/sign-up',
    );
  });

  it('shows the Story Atlas’s own map, with its ties in words and working switches', async () => {
    drawPage();
    const band = await screen.findByRole('region', { name: 'Keep track of every character' });
    const friends = await within(band).findByRole('button', { name: 'Allies' });
    expect(within(band).getByText('Mara Rus is a friend of Teo Stan')).toBeInTheDocument();
    expect(friends).toHaveAttribute('aria-pressed', 'true');
    fireEvent.click(friends);
    expect(friends).toHaveAttribute('aria-pressed', 'false');
    // There is no real story behind the sample, so no card is a link.
    expect(within(band).getAllByRole('link')).toHaveLength(1);
  });

  it('draws the cards’ covers, messages, devices and bylines, and the band’s picture', async () => {
    const { container } = drawPage();
    const cards = await screen.findByRole('region', { name: 'What you get' });
    expect(within(cards).getByText('Chapter 2 is out')).toBeVisible();
    expect(within(cards).getAllByText('Saved')).toHaveLength(3);
    expect(within(cards).getByText('you')).toBeVisible();
    expect(container.querySelector('img[src="/landing/paper.webp"]')).not.toBeNull();
  });
});
