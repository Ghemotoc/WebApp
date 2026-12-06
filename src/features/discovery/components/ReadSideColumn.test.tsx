/**
 * Unit tests for the Read page's side column (NEWLOOK-4, board A04): a member gets the Writing
 * card, Continue reading and the writers, in that order; a visitor gets the writers only. The
 * boxes themselves are stand-ins; the test is about which ones show and their order.
 */
import { screen } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import { ReadSideColumn } from './ReadSideColumn';

/** Who is signed in during each test (null for a visitor). */
const state = vi.hoisted(() => ({ userId: null as string | null }));

vi.mock('@/features/auth/hooks/useSession', () => ({
  useSession: () => ({ userId: state.userId, isKnown: true }),
}));
vi.mock('@/features/hub/components/HomeWritingCard', () => ({
  HomeWritingCard: () => <p>Writing card</p>,
}));
vi.mock('@/features/hub/components/HomeSideContinue', () => ({
  HomeSideContinue: ({ skipFirst }: { skipFirst?: boolean }) => (
    <p>{`Continue reading, skip first: ${String(skipFirst)}`}</p>
  ),
}));
vi.mock('./ReadWritersToFollow', () => ({
  ReadWritersToFollow: () => <p>Writers to follow</p>,
}));

describe('ReadSideColumn', () => {
  beforeEach(() => {
    state.userId = null;
  });

  it('shows a member the Writing card, Continue reading from the first story, then the writers', () => {
    state.userId = 'member-id';
    renderWithProviders(<ReadSideColumn />);
    const column = screen.getByRole('complementary');
    const boxes = Array.from(column.querySelectorAll('p')).map((box) => box.textContent);
    expect(boxes).toEqual([
      'Writing card',
      'Continue reading, skip first: false',
      'Writers to follow',
    ]);
  });

  it('shows a visitor the writers only', () => {
    renderWithProviders(<ReadSideColumn />);
    const column = screen.getByRole('complementary');
    expect(column).toHaveTextContent('Writers to follow');
    expect(screen.queryByText('Writing card')).toBeNull();
    expect(screen.queryByText(/Continue reading/)).toBeNull();
  });
});
