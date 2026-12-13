/**
 * Tests for HelpPlansBox: the Help centre shows the plans with a link to the plans page (Robert,
 * 13 Dec 2026: "the plans should also be in help so people can see them as well").
 */
import { render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it } from 'vitest';

import { HelpPlansBox } from './HelpPlansBox';

describe('HelpPlansBox', () => {
  it('names the plans and links to the plans page', () => {
    render(
      <MemoryRouter>
        <HelpPlansBox />
      </MemoryRouter>,
    );
    expect(
      screen.getByRole('heading', { level: 2, name: 'website.help.plans.heading' }),
    ).toBeInTheDocument();
    expect(screen.getByRole('link', { name: 'website.help.plans.link' })).toHaveAttribute(
      'href',
      '/c/plans',
    );
  });
});
