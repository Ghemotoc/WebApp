/**
 * Tests for the blocks S1-E11-99 added to the product pages: the recipe whose amounts follow the
 * servings, the cook view and the how-to guide's card.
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
  return { id: `cookbooks-${kind}`, kind, ...shared, en: words, ro: words } satisfies LandingBlock;
}

/** The page's blocks, shortened. */
const blocks: LandingBlock[] = [
  block(
    'hero',
    { title: 'Write a cookbook online', button_label: 'Join free' },
    { showcase: 'tool', tint: 'yellow', link: '/write/new' },
  ),
  block('try_recipe', {
    heading: 'Bean soup',
    serves: '4',
    ingredients: '300 | g | beans\n2 | | onions',
    recipe_steps: 'Soak.\nBoil.',
  }),
  block('cook_view', {
    heading: 'One step at a time',
    recipe_steps: 'Soak.\nBoil. | 10 | start\nStir.',
  }),
  block('guide_card', {
    heading: 'Safety first',
    title: 'Fix a chair',
    parts: 'Tools | Screwdriver\nSafety | Open a window.',
  }),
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

describe('the Cookbooks page', () => {
  it('changes the amounts with the servings', async () => {
    drawPage();
    const recipe = await screen.findByRole('region', { name: 'Bean soup' });
    const more = await within(recipe).findByRole('button', { name: 'More servings' });
    expect(within(recipe).getByText('300 g')).toBeVisible();
    fireEvent.click(more);
    expect(within(recipe).getByText('375 g')).toBeVisible();
    fireEvent.click(more);
    expect(within(recipe).getByText('450 g')).toBeVisible();
    expect(within(recipe).getByText('3')).toBeVisible();
  });

  it('shows one step at a time, from the step marked start', async () => {
    drawPage();
    const band = await screen.findByRole('region', { name: 'One step at a time' });
    expect(await within(band).findByText('Step 2 of 3')).toBeVisible();
    expect(within(band).getByText('Boil.')).toBeVisible();
    fireEvent.click(within(band).getByRole('button', { name: 'Next step' }));
    expect(within(band).getByText('Stir.')).toBeVisible();
    expect(within(band).queryByText('Boil.')).toBeNull();
    expect(within(band).getByRole('button', { name: 'Next step' })).toHaveAttribute(
      'aria-disabled',
      'true',
    );
  });

  it('names what a guide needs, each with its words', async () => {
    drawPage();
    const band = await screen.findByRole('region', { name: 'Safety first' });
    expect(within(band).getByRole('heading', { name: 'Fix a chair' })).toBeVisible();
    expect(
      within(band)
        .getAllByRole('term')
        .map((term) => term.textContent),
    ).toEqual(['Tools', 'Safety']);
  });
});
