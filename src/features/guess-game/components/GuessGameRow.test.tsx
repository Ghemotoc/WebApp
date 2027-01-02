/**
 * Tests for the row "Guess the title" in Story settings (S1-E11-114, board D24b): one line and the
 * right buttons for each state, and nothing at all when the choice isn't there.
 */
import { fireEvent, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import type { GuessGameStory } from '../api/guessGame';

import { GuessGameRow } from './GuessGameRow';

const stop = vi.fn();
let story: GuessGameStory | null = null;
vi.mock('../hooks/useGuessGame', () => ({
  useGuessGame: () => ({ story, stop: { mutate: stop, isPending: false, isError: false } }),
}));

/** Shows the row for one state. */
function show(changes: Partial<GuessGameStory> | null) {
  story =
    changes === null
      ? null
      : { state: 'ready', picked: 0, since: null, left: 0, chapters: [], picks: [], ...changes };
  renderWithProviders(
    <MemoryRouter>
      <GuessGameRow slug="under-the-lift" />
    </MemoryRouter>,
    'en',
  );
}

/** The names of the link and the button, in order. */
const actions = () =>
  [...screen.queryAllByRole('link'), ...screen.queryAllByRole('button')].map(
    (item) => item.textContent,
  );

describe('the row in Story settings', () => {
  beforeEach(() => vi.clearAllMocks());

  it('shows nothing when the choice is not there for the writer', () => {
    show(null);
    expect(screen.queryByText('Guess the title')).toBeNull();
  });

  it('invites to pick paragraphs before a yes', () => {
    show({});
    expect(screen.getByText(/Up to three paragraphs can show/)).toBeVisible();
    expect(actions()).toEqual(['Pick paragraphs']);
    expect(screen.getByRole('link')).toHaveAttribute(
      'href',
      '/write/s/under-the-lift/settings/guess-the-title',
    );
  });

  it('says how many are in the game and since when, and stops at once', () => {
    show({ picked: 2, since: '2027-01-12T10:00:00Z' });
    expect(screen.getByRole('group')).toHaveTextContent('2 paragraphs in the game since');
    expect(actions()).toEqual(['Change', 'Stop showing']);
    fireEvent.click(screen.getByRole('button', { name: 'Stop showing' }));
    expect(stop).toHaveBeenCalledOnce();
  });

  it('says that one left because its chapter changed', () => {
    show({ picked: 1, left: 1, since: '2027-01-12T10:00:00Z' });
    expect(screen.getByRole('group')).toHaveTextContent(
      '1 paragraph in the game. One left because the chapter changed.',
    );
    expect(actions()).toEqual(['Pick again', 'Stop showing']);
  });

  it('says when the story is too short, with nothing to press', () => {
    show({ state: 'too_short' });
    expect(screen.getByText(/This opens when the story is longer/)).toBeVisible();
    expect(actions()).toEqual([]);
  });

  it('still lets the writer stop while the story can not show', () => {
    show({ state: 'not_now', since: '2027-01-12T10:00:00Z' });
    expect(actions()).toEqual(['Stop showing']);
  });
});
