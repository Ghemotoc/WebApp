/**
 * Tests for the block S1-E11-98 added to the product pages: a space to name and color.
 * Calls: LandingPageView through renderWithProviders, so the lazy chunks load as for a visitor.
 */
import { fireEvent, screen, within } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it } from 'vitest';

import type { LandingBlock } from '@/schemas/landingPages';
import { renderWithProviders } from '@/test/renderWithProviders';

import { LandingPageView } from '../LandingPageView';

/** Counts the pages drawn, so each test gets a box this tab does not remember. */
let drawnPages = 0;

/** The page's blocks, shortened. */
function blocksOf(boxId: string): LandingBlock[] {
  const hero = { title: 'Start a group', button_label: 'Create a space' };
  const space = {
    heading: 'Slow Readers Club',
    owner_name: 'inkwolf',
    body: 'One book a month.',
    thread_lines: 'Read first | inkwolf | pinned\nChapter 2 | teo_ink | last reply today',
    space_rules: 'Say the chapter.\nNo endings.',
  };
  return [
    {
      id: 'clubs-hero',
      kind: 'hero',
      showcase: 'tool',
      tint: 'sky',
      link: '/spaces/new',
      en: hero,
      ro: hero,
    },
    { id: boxId, kind: 'try_space', en: space, ro: space },
  ];
}

/** Draws the page as a visitor sees it and waits for the space. */
async function drawSpace() {
  drawnPages += 1;
  renderWithProviders(
    <MemoryRouter>
      <LandingPageView
        content={{ theme: 'plum', blocks: blocksOf(`clubs-space-${String(drawnPages)}`) }}
        language="en"
        hasEnded={false}
        pageType="information"
        extras={{ pictures: {}, featured: null, reminder: null }}
      />
    </MemoryRouter>,
    'en',
  );
  return screen.findByRole('region', { name: 'Slow Readers Club' }, { timeout: 5000 });
}

describe('the Book clubs page’s space', () => {
  it('takes the name a visitor types, and keeps its place when the field is empty', async () => {
    const space = await drawSpace();
    const field = screen.getByLabelText('Name');
    fireEvent.change(field, { target: { value: 'Moth Club' } });
    expect(within(space).getByRole('heading', { level: 2, name: 'Moth Club' })).toBeVisible();
    fireEvent.change(field, { target: { value: '' } });
    expect(within(space).getByText('One book a month.')).toBeVisible();
    expect(field).toHaveAttribute('maxlength', '60');
  });

  it('paints the banner in the picked color and names it', async () => {
    const space = await drawSpace();
    expect(within(space).getByTestId('space-banner-band')).toHaveAttribute('data-banner', 'lilac');
    fireEvent.click(screen.getByRole('radio', { name: 'Forest' }));
    expect(within(space).getByTestId('space-banner-band')).toHaveAttribute('data-banner', 'forest');
    expect(screen.getByText('Chosen: Forest')).toBeVisible();
    // No picture can be uploaded here, so the box does not speak of one.
    expect(screen.queryByText(/2800/)).toBeNull();
  });

  it('says how people join, before and after a press', async () => {
    const space = await drawSpace();
    expect(within(space).getByText('Anyone in this age group joins at once.')).toBeVisible();
    fireEvent.click(within(space).getByRole('button', { name: 'Join space' }));
    expect(within(space).getByText('You’re a member of this space.')).toBeVisible();
    fireEvent.click(screen.getByRole('radio', { name: 'By request' }));
    expect(within(space).getByText('The owner approves new members.')).toBeVisible();
    fireEvent.click(within(space).getByRole('button', { name: 'Join space' }));
    expect(within(space).getByText(/inkwolf sees the request/)).toBeVisible();
    expect(within(space).getByRole('button', { name: 'Take back request' })).toBeVisible();
  });

  it('shows the threads and the rules, and no member count', async () => {
    const space = await drawSpace();
    expect(within(space).getByText('by teo_ink · last reply today')).toBeVisible();
    expect(within(space).getByRole('heading', { level: 3, name: 'Space rules' })).toBeVisible();
    expect(within(space).getByText('No endings.')).toBeVisible();
    expect(within(space).queryByText(/\d+ members?/)).toBeNull();
  });
});
