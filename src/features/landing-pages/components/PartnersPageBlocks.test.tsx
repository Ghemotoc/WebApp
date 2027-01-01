/**
 * Tests for the parts that the page "Team up with us" brought (S1-E20-16): the hero with a ball of
 * fluff, cards that stay open on phones and a closing band with its quiet link alone.
 * Calls: LandingPageView through renderWithProviders, as a visitor gets the page.
 */
import { screen, within } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { afterEach, describe, expect, it, vi } from 'vitest';

import type { LandingBlock, LandingContent } from '@/schemas/landingPages';
import { renderWithProviders } from '@/test/renderWithProviders';

import { LandingPageView } from './LandingPageView';

/** The same words in both languages, for the fields a test doesn't compare. */
function bothLanguages<Words>(words: Words) {
  return { en: words, ro: words };
}

const closing: LandingBlock = {
  id: 'contact',
  kind: 'closing',
  tint: 'sky',
  link: '/contact',
  ...bothLanguages({ heading: 'Tell us', body: 'A person reads it.', second_label: 'Contact us' }),
};

/** The page, with the closing band a test wants. */
function pageWith(closingBlock: LandingBlock): LandingContent {
  return {
    theme: 'plum',
    blocks: [
      {
        id: 'hero',
        kind: 'hero',
        showcase: 'fluff',
        tint: 'yellow',
        link: '/contact',
        button_direct: true,
        ...bothLanguages({
          title: 'Team up',
          intro: 'What could we do?',
          button_label: 'Write to us',
        }),
      },
      {
        id: 'cards',
        kind: 'icon_cards',
        heading_hidden: true,
        cards_open: true,
        ...bothLanguages({
          heading: 'Schools and sponsors',
          icon_lines:
            'Schools | A space each. | cap | sky | For teachers > /c/teachers\nSponsors | No ads now. | megaphone | lilac',
        }),
      },
      closingBlock,
    ],
  };
}

/** Shows a page in English. */
function showPage(content: LandingContent) {
  return renderWithProviders(
    <MemoryRouter>
      <LandingPageView
        content={content}
        language="en"
        hasEnded={false}
        pageType="information"
        extras={{ pictures: {}, featured: null, reminder: null }}
      />
    </MemoryRouter>,
    'en',
  );
}

describe('the page "Team up with us"', () => {
  afterEach(() => vi.unstubAllGlobals());

  it('opens with the words, a button straight to Contact us and a picture nobody has to read', async () => {
    showPage(pageWith({ ...closing, main_button_hidden: true }));
    // The sections are a chunk of their own, so the button is what says that they have loaded.
    const button = await screen.findByRole('link', { name: 'Write to us' });
    expect(button).toHaveAttribute('href', '/contact');
    const header = button.closest('header');
    expect(header).toHaveTextContent('Team upWhat could we do?');
    expect(header?.querySelector('img')).toHaveAttribute('alt', '');
  });

  it('keeps every card open on a phone', async () => {
    vi.stubGlobal('matchMedia', (query: string) => ({
      matches: true,
      media: query,
      addEventListener: () => undefined,
      removeEventListener: () => undefined,
    }));
    const { container } = showPage(pageWith(closing));
    expect(await screen.findByText('A space each.')).toBeVisible();
    expect(screen.getByText('No ads now.')).toBeVisible();
    expect(container.querySelector('details')).toBeNull();
  });

  it('closes with the quiet link alone and no picture when staff choose so', async () => {
    showPage(pageWith({ ...closing, main_button_hidden: true, picture_hidden: true }));
    const band = await screen.findByRole('region', { name: 'Tell us' });
    expect(within(band).getAllByRole('link')).toHaveLength(1);
    expect(within(band).getByRole('link', { name: 'Contact us' })).toBeVisible();
    expect(band.querySelector('img')).toBeNull();
  });

  it('keeps the main button and the picture of every other closing band', async () => {
    showPage(pageWith(closing));
    const band = await screen.findByRole('region', { name: 'Tell us' });
    expect(within(band).getAllByRole('link')).toHaveLength(2);
    expect(band.querySelector('img')).not.toBeNull();
  });
});
