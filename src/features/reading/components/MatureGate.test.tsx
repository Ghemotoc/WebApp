/**
 * Tests for the mature-content gate (story MATURE-1, boards B23 and B23b): what each ask shows,
 * how a member's and a visitor's answer is kept, and that "Go back" leaves the work.
 */
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { createMemoryRouter, RouterProvider } from 'react-router';

import { AppProviders } from '@/app/AppProviders';
import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';
import { createI18n } from '@/lib/i18n';
import type { AppSupabaseClient } from '@/lib/supabase';
import { hasVisitorSaidAdult, resetVisitorAdultForTests } from '@/lib/visitorAdult';
import { hasVisitorSaidMature, resetVisitorMatureForTests } from '@/lib/visitorMature';

import { MatureGate, type MatureGateProps } from './MatureGate';

vi.mock('@/features/auth/hooks/useSession', () => ({ useSession: vi.fn() }));
vi.mock('@/features/account/hooks/useMyNames', () => ({ requireClient: vi.fn() }));

/** The work the gate stands in front of in every test. */
const justine: Omit<MatureGateProps, 'gate'> = {
  title: 'Justine',
  author: 'Marquis de Sade',
  contentNote: 'This classic has scenes many readers find disturbing.',
};

/**
 * Draws the gate on a work's page, opened from a list page so "Go back" has somewhere to go.
 *
 * @param gate - what the gate asks
 * @returns the router, to read where "Go back" went
 */
function renderGate(gate: MatureGateProps['gate']) {
  const router = createMemoryRouter(
    [
      { path: '/discover', element: <p>Discover page</p> },
      { path: '/c/justine', element: <MatureGate gate={gate} {...justine} /> },
    ],
    { initialEntries: ['/discover', '/c/justine'], initialIndex: 1 },
  );
  render(
    <AppProviders i18n={createI18n('en')}>
      <RouterProvider router={router} />
    </AppProviders>,
  );
  return router;
}

beforeEach(() => {
  vi.mocked(useSession).mockReturnValue({ userId: null, isKnown: true });
});

afterEach(() => {
  resetVisitorMatureForTests();
  resetVisitorAdultForTests();
  window.sessionStorage.clear();
  window.localStorage.clear();
  vi.clearAllMocks();
});

describe('the mature-content gate', () => {
  it('names the work, the writer’s note and that it is for adults only', () => {
    renderGate('answer');

    expect(screen.getByRole('heading', { name: 'This work has mature content' })).toBeVisible();
    expect(screen.getByText(/by Marquis de Sade\./)).toHaveTextContent(
      'Justine by Marquis de Sade. This classic has scenes many readers find disturbing. It is for adults only.',
    );
  });

  it('keeps a visitor’s answer for this visit only, together with the 18+ answer', async () => {
    renderGate('answer');

    expect(screen.getByText('We ask again on each visit.')).toBeVisible();
    fireEvent.click(screen.getByRole('button', { name: 'I’m 18 or over, open it' }));

    await waitFor(() => expect(hasVisitorSaidMature()).toBe(true));
    expect(hasVisitorSaidAdult()).toBe(true);
  });

  it('saves a member’s answer once for the account', async () => {
    vi.mocked(useSession).mockReturnValue({ userId: 'member-1', isKnown: true });
    const rpc = vi.fn().mockResolvedValue({ data: null, error: null });
    vi.mocked(requireClient).mockResolvedValue({ rpc } as unknown as AppSupabaseClient);
    renderGate('answer');

    expect(screen.getByText('We ask once on this account.')).toBeVisible();
    fireEvent.click(screen.getByRole('button', { name: 'I’m 18 or over, open it' }));

    await waitFor(() => expect(rpc).toHaveBeenCalledWith('confirm_mature_content'));
    expect(hasVisitorSaidMature()).toBe(false);
  });

  it('says so in plain words when a member’s answer can’t be saved', async () => {
    vi.mocked(useSession).mockReturnValue({ userId: 'member-1', isKnown: true });
    const rpc = vi.fn().mockResolvedValue({ data: null, error: { message: 'offline' } });
    vi.mocked(requireClient).mockResolvedValue({ rpc } as unknown as AppSupabaseClient);
    renderGate('answer');

    fireEvent.click(screen.getByRole('button', { name: 'I’m 18 or over, open it' }));

    expect(
      await screen.findByText('The answer couldn’t be saved. Try again in a moment.'),
    ).toBeVisible();
  });

  it('asks a member for the Didit check where the law asks for one (B23b)', () => {
    vi.mocked(useSession).mockReturnValue({ userId: 'member-1', isKnown: true });
    renderGate('age_check');

    expect(screen.getByRole('button', { name: 'Check my age' })).toBeVisible();
    expect(screen.getByText(/the law asks us to check your age/)).toBeVisible();
    expect(screen.queryByRole('button', { name: 'I’m 18 or over, open it' })).toBeNull();
  });

  it('sends a visitor to log in or join first where the law asks for a check (B23b)', () => {
    renderGate('log_in');

    expect(screen.getByRole('link', { name: 'Log in' })).toHaveAttribute(
      'href',
      `/sign-in?next=${encodeURIComponent('/c/justine')}`,
    );
    expect(screen.getByRole('link', { name: 'Join free' })).toBeVisible();
    expect(screen.getByText(/Log in or join to check your age\./)).toBeVisible();
  });

  it('goes back to the page the reader came from', async () => {
    const router = renderGate('answer');

    fireEvent.click(screen.getByRole('button', { name: 'Go back' }));

    await waitFor(() => expect(router.state.location.pathname).toBe('/discover'));
  });
});
