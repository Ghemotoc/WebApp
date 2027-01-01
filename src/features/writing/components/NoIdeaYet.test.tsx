/** NoIdeaYet: who sees the way to the writing prompts on a new story (S1-E21-01). */
import { screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import { NoIdeaYet } from './NoIdeaYet';

/** Draws the line on a new story opened at the given address. */
function renderAt(address: string) {
  renderWithProviders(
    <MemoryRouter initialEntries={[address]}>
      <NoIdeaYet />
    </MemoryRouter>,
    'en',
  );
}

describe('NoIdeaYet', () => {
  it('leads a writer without an idea to the prompts', () => {
    renderAt('/write/new');
    expect(screen.getByText(/No idea yet\?/)).toBeInTheDocument();
    expect(screen.getByRole('link', { name: 'Pick a writing prompt.' })).toHaveAttribute(
      'href',
      '/prompts',
    );
  });

  it.each(['?prompt=1', '?guide=how-to-start-a-story', '?from=sketch'])(
    'says nothing to a writer who came with %s',
    (search) => {
      renderAt(`/write/new${search}`);
      expect(screen.queryByRole('link')).not.toBeInTheDocument();
    },
  );
});
