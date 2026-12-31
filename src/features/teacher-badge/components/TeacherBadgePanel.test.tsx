/**
 * Tests for TeacherBadgePanel while no form is open (story S1-E2-34; Robert, 28 Dec 2026: "No,
 * contract first"): without a badge the panel says that the school signs an agreement first, and it
 * asks for nothing. e2e/teacher-badge.spec.ts covers the same in a real browser.
 */
import { screen } from '@testing-library/react';
import { expect, test, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import type { MyTeacherCheck } from '../api/teacherBadge';
import type { useMyTeacherCheck } from '../hooks/useMyTeacherCheck';

import { TeacherBadgePanel } from './TeacherBadgePanel';

vi.mock('react-router', () => ({
  // A plain link is enough here: the panel only needs an address, not a router.
  Link: ({ to, children }: { to: string; children: React.ReactNode }) => (
    <a href={to}>{children}</a>
  ),
}));

/** The panel's sending state; nothing is ever sent in these tests. */
const idleState = {} as ReturnType<typeof useMyTeacherCheck>;

/** An adult who may ask and has asked for nothing yet. */
const noBadge: MyTeacherCheck = {
  isTeacher: false,
  badgeSince: null,
  canAsk: true,
  latest: null,
};

/** Draws the panel in English for one state of the badge. */
function renderPanel(teacherCheck: MyTeacherCheck) {
  return renderWithProviders(
    <TeacherBadgePanel idPrefix="test" teacherCheck={teacherCheck} state={idleState} />,
    'en',
  );
}

test('without a badge the panel says the school signs first and links to Contact us', async () => {
  const { container } = renderPanel(noBadge);
  expect(await screen.findByText(/after the school has signed an agreement/)).toBeInTheDocument();
  expect(screen.getByRole('link', { name: /^Write to us/ })).toHaveAttribute('href', '/contact');
  expect(container.querySelectorAll('input, button, fieldset')).toHaveLength(0);
});

test('a teacher who has the badge reads nothing about an agreement', async () => {
  renderPanel({ ...noBadge, isTeacher: true, badgeSince: '2026-12-01T10:00:00Z', canAsk: false });
  expect(await screen.findByText(/You’ve had the Teacher badge since/)).toBeInTheDocument();
  expect(screen.queryByText(/after the school has signed/)).not.toBeInTheDocument();
});

test('a request that was turned down shows its reason and no "Try again"', async () => {
  renderPanel({
    ...noBadge,
    latest: {
      way: 'proof',
      status: 'rejected',
      schoolDomain: null,
      requestedAt: '2026-12-20T10:00:00Z',
      decidedAt: '2026-12-28T10:00:00Z',
      reason: 'The school signs first.',
      linkExpiresAt: null,
    },
  });
  expect(await screen.findByText(/The school signs first\./)).toBeInTheDocument();
  expect(screen.queryByText(/Try again/)).not.toBeInTheDocument();
});
