/**
 * Tests for the Account deleted page (story S1-E13-16; board J18c).
 * Proves that it opens only after a deletion in this tab, names the username, and says honestly
 * whether the email that confirms it left.
 */
import { screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import type { JustDeleted } from '../lib/justDeleted';

import { AccountDeletedPage } from './AccountDeletedPage';

/** What was deleted in this tab, set by the tests. */
let justDeleted: JustDeleted | null = null;

vi.mock('../lib/justDeleted', () => ({ readJustDeleted: () => justDeleted }));

beforeEach(() => {
  justDeleted = null;
});

/** Draws the page in English, inside a router for its link and its redirect. */
function renderPage() {
  renderWithProviders(
    <MemoryRouter initialEntries={['/account-deleted']}>
      <AccountDeletedPage />
    </MemoryRouter>,
    'en',
  );
}

describe('the Account deleted page', () => {
  it('shows nothing to somebody who did not just delete an account', () => {
    renderPage();
    expect(screen.queryByText('Account deleted')).toBeNull();
  });

  it('names the account, what stays and the email', async () => {
    justDeleted = { handle: 'lia.writes', emailSent: true };
    renderPage();
    expect(await screen.findByRole('heading', { name: 'Account deleted' })).toBeTruthy();
    expect(screen.getByText('lia.writes is deleted')).toBeTruthy();
    expect(screen.getByText('An email confirms it.')).toBeTruthy();
    expect(screen.getByRole('link', { name: 'Done' }).getAttribute('href')).toBe('/');
  });

  it('says so when the email did not go out', async () => {
    justDeleted = { handle: 'lia.writes', emailSent: false };
    renderPage();
    expect(await screen.findByText(/didn’t go out/)).toBeTruthy();
  });
});
