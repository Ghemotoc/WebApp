/**
 * Tests the links from inside a chapter to what the writer shares (S1-E21-05): one for each
 * shared part, with the readers' address, and nothing at all when nothing is shared.
 *
 * Who runs it: `npm test`. What it calls: ContentsWorldLinks, with a plan given by hand.
 */
import { screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it } from 'vitest';

import type { PlanArea, PublicPlan } from '@/features/atlas/api/publicPlan';
import { renderWithProviders } from '@/test/renderWithProviders';

import { sharedAreaIcons } from '../lib/sharedAreaIcons';

import { ContentsWorldLinks } from './ContentsWorldLinks';

/** Draws the links for a plan that shares these parts, or for a plan that isn't there. */
function drawWith(areas: PlanArea[] | null) {
  const plan = areas === null ? null : ({ storySlug: 'the-mill', areas } as unknown as PublicPlan);
  renderWithProviders(
    <MemoryRouter>
      <ContentsWorldLinks plan={plan} />
    </MemoryRouter>,
    'en',
  );
}

describe('the links in Contents', () => {
  it('open the characters and the map the writer shares', () => {
    drawWith(['characters', 'relationship_map']);
    expect(screen.getByRole('link', { name: 'Characters' })).toHaveAttribute(
      'href',
      '/s/the-mill/atlas/characters',
    );
    expect(screen.getByRole('link', { name: 'Relationship map' })).toHaveAttribute(
      'href',
      '/s/the-mill/atlas/map',
    );
    expect(screen.getAllByRole('link')).toHaveLength(2);
  });

  it('each have an icon of their own', () => {
    const icons = Object.values(sharedAreaIcons);
    expect(new Set(icons).size).toBe(icons.length);
  });

  it('are not there when the writer shares nothing', () => {
    drawWith([]);
    expect(screen.queryByRole('navigation')).not.toBeInTheDocument();
  });

  it('are not there when the reader may not read the plan', () => {
    drawWith(null);
    expect(screen.queryByRole('navigation')).not.toBeInTheDocument();
  });
});
