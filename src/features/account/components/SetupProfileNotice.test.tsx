/**
 * Where the set-up notices show (S1-E3-19): the optional one only on pages a person browses, the
 * username one everywhere.
 */
import { screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import { SetupProfileNotice } from './SetupProfileNotice';

const account = vi.hoisted(() => ({ handle: null as string | null }));

vi.mock('../hooks/useMyNames', () => ({
  useMyNames: () => ({ names: { handle: account.handle, penName: null } }),
}));
vi.mock('@/features/onboarding/hooks/useMyOnboarding', () => ({
  useMyOnboarding: () => ({ onboarding: { isDue: true } }),
}));

/** The heading of the notice on a page, or null. */
function noticeOn(pathname: string): string | null {
  const { unmount } = renderWithProviders(
    <MemoryRouter initialEntries={[pathname]}>
      <SetupProfileNotice />
    </MemoryRouter>,
    'en',
  );
  const heading = screen.queryByRole('heading')?.textContent ?? null;
  unmount();
  return heading;
}

describe('SetupProfileNotice', () => {
  beforeEach(() => {
    account.handle = 'ana.walks';
  });

  it('offers the rest of setup on Home', () => {
    expect(noticeOn('/')).toBe('Finish setting up your profile');
  });

  it('stays off the editor, the new story form and the email confirmation', () => {
    expect(noticeOn('/write/s/a-story/c/ab12cd34')).toBeNull();
    expect(noticeOn('/write/new')).toBeNull();
    expect(noticeOn('/auth/confirm')).toBeNull();
  });

  it('asks for a username on every page', () => {
    account.handle = null;
    expect(noticeOn('/write/new')).toBe('Choose a username');
  });
});
