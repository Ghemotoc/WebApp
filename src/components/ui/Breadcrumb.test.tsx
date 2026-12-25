/**
 * Tests for Breadcrumb: the trail above a page's title, drawn one way on every page (S1-E3-23).
 */
import { render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it } from 'vitest';

import { Breadcrumb } from './Breadcrumb';

describe('Breadcrumb', () => {
  it('links every step but the last and says which language a title is in', () => {
    render(
      <MemoryRouter>
        <Breadcrumb
          label="Where you are"
          steps={[
            { label: 'Writing', to: '/write' },
            { label: 'Stația meteo', to: '/write/s/statia', lang: 'ro' },
            { label: 'Chapters' },
          ]}
        />
      </MemoryRouter>,
    );
    expect(screen.getAllByRole('link').map((link) => link.textContent)).toEqual([
      'Writing',
      'Stația meteo',
    ]);
    expect(screen.getByRole('link', { name: 'Stația meteo' })).toHaveAttribute('lang', 'ro');
    expect(screen.getByRole('link', { name: 'Writing' })).not.toHaveAttribute('lang');
    expect(screen.getByText('Chapters')).toHaveAttribute('aria-current', 'page');
  });

  it('draws the small chevron between the steps, never a slash', () => {
    render(
      <MemoryRouter>
        <Breadcrumb
          label="Where you are"
          steps={[{ label: 'Forums', to: '/' }, { label: 'Tea' }]}
        />
      </MemoryRouter>,
    );
    const trail = screen.getByRole('navigation', { name: 'Where you are' });
    expect(trail.querySelectorAll('svg')).toHaveLength(1);
    expect(trail).toHaveTextContent('ForumsTea');
  });
});
