/**
 * Unit tests for the Read page's row of cards (AUDIT-3, live vs design audit, Robert, 28 Nov
 * 2026): the row has as many columns as cards, so a lone card never sits in a third of the row.
 * The data hooks and the cards themselves are stand-ins; the test is about the row's columns.
 */
import { screen } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import { ReadSideColumn } from './ReadSideColumn';

/** What the stand-in hooks answer in each test. */
const state = vi.hoisted(() => ({
  cards: null as null | { continueReading: unknown; draft: unknown; mayWrite: boolean },
  hasWriters: false,
}));

vi.mock('../hooks/useDiscoverCards', () => ({
  useDiscoverCards: () => ({ cards: state.cards }),
}));
vi.mock('../hooks/useSuggestedWriters', () => ({
  useSuggestedWriters: () => ({ toFollow: [], rising: [], hasAny: state.hasWriters }),
}));
vi.mock('@/features/account/hooks/useMyNames', () => ({
  useMyNames: () => ({ names: { handle: 'lia', penName: 'Lia' } }),
}));
vi.mock('./ContinueCard', () => ({ ContinueCard: () => <p>Continue card</p> }));
vi.mock('./DraftCard', () => ({ DraftCard: () => <p>Draft card</p> }));
vi.mock('./NewStoryCard', () => ({ NewStoryCard: () => <p>New story card</p> }));
vi.mock('./ReadWritersBox', () => ({ ReadWritersBox: () => <p>Writers box</p> }));

/**
 * Draws the row and returns it.
 *
 * @param withWriters - true when nothing is featured, so the writers' box may join the row
 * @returns the row's landmark element
 */
function drawRow(withWriters: boolean): HTMLElement {
  renderWithProviders(<ReadSideColumn withWriters={withWriters} />);
  return screen.getByRole('complementary');
}

describe('ReadSideColumn', () => {
  beforeEach(() => {
    state.cards = null;
    state.hasWriters = false;
  });

  it('gives a lone Continue reading card the whole row when nothing is featured', () => {
    state.cards = { continueReading: {}, draft: null, mayWrite: false };
    const row = drawRow(true);
    expect(row.className).toContain('min-[900px]:grid-cols-1');
    expect(screen.queryByText('Writers box')).not.toBeInTheDocument();
  });

  it('splits the row in two for Continue reading and the writers box', () => {
    state.cards = { continueReading: {}, draft: null, mayWrite: false };
    state.hasWriters = true;
    const row = drawRow(true);
    expect(row.className).toContain('min-[900px]:grid-cols-2');
    expect(screen.getByText('Writers box')).toBeInTheDocument();
  });

  it('keeps three columns for three cards', () => {
    state.cards = { continueReading: {}, draft: {}, mayWrite: true };
    const row = drawRow(false);
    expect(row.className).toContain('min-[900px]:grid-cols-3');
  });

  it('puts four cards in two rows of two', () => {
    state.cards = { continueReading: {}, draft: {}, mayWrite: true };
    state.hasWriters = true;
    const row = drawRow(true);
    expect(row.className).toContain('min-[900px]:grid-cols-2');
  });

  it('draws nothing when no card has anything to show', () => {
    state.cards = { continueReading: null, draft: null, mayWrite: false };
    renderWithProviders(<ReadSideColumn withWriters={true} />);
    expect(screen.queryByRole('complementary')).not.toBeInTheDocument();
  });
});
