/**
 * Tests for "Delete the account?" (story S1-E13-03; board J17, NEWLOOK-12b).
 * Proves the bundle's done-when line: pressing "Delete in 14 days" before the username is typed
 * says what is missing beside the field and deletes nothing; a wrong name says so too; the
 * username itself asks for the deletion; an old log-in shows "Log in again to confirm" instead of
 * the field. And of Delete now (S1-E13-16): it isn't there while the switch is off; it asks for the
 * username too; Enter chooses the 14 days; what other people lose is named; a closing account is
 * offered only Delete now; a refusal is said in plain words.
 */
import { fireEvent, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import { DeleteAccountDialog } from './DeleteAccountDialog';

/** The deletion request the dialog sends, watched by the tests. */
const requestDeletion = vi.fn();
/** Delete now, watched by the tests. */
const deleteNow = vi.fn();
/** What Delete now answered, set by the tests. */
let nowOutcome: { outcome: string } | undefined;

vi.mock('../hooks/useAccountDeletion', () => ({
  useRequestAccountDeletion: () => ({
    mutate: requestDeletion,
    isPending: false,
    isError: false,
    data: undefined,
  }),
}));

vi.mock('../hooks/useDeleteAccountNow', () => ({
  useDeleteAccountNow: () => ({
    mutate: deleteNow,
    reset: () => undefined,
    isPending: false,
    isError: false,
    data: nowOutcome,
  }),
  useDeletionEffects: (isEnabled: boolean) => ({
    data: isEnabled ? { classes: 2, spaces: 1, contestEntries: 0 } : undefined,
    isError: false,
  }),
}));

vi.mock('@/features/account/hooks/useMyNames', () => ({
  useMyNames: () => ({ names: { handle: 'lia.writes' } }),
}));

vi.mock('./ConfirmLogIn', () => ({
  ConfirmLogIn: () => <p>Log in again to confirm</p>,
}));

beforeEach(() => {
  // jsdom has no <dialog> methods; these stand in for the browser's.
  HTMLDialogElement.prototype.showModal = function showModal(this: HTMLDialogElement) {
    this.open = true;
  };
  HTMLDialogElement.prototype.close = function close(this: HTMLDialogElement) {
    this.open = false;
  };
  requestDeletion.mockReset();
  deleteNow.mockReset();
  nowOutcome = undefined;
});

/**
 * Draws the dialog in English.
 *
 * @param signedInRecently - whether the last log-in is fresh
 * @param choice - whether Delete now is on and whether the account is closing
 */
function renderDialog(signedInRecently = true, choice = { canDeleteNow: false, isClosing: false }) {
  renderWithProviders(
    <MemoryRouter>
      <DeleteAccountDialog
        isOpen
        deletionDays={14}
        signedInRecently={signedInRecently}
        {...choice}
        onClose={() => undefined}
      />
    </MemoryRouter>,
    'en',
  );
}

describe('the Delete the account dialog', () => {
  it('says what is missing beside the field and deletes nothing when no username is typed', async () => {
    renderDialog();
    const deleteButton = await screen.findByRole('button', { name: 'Delete in 14 days' });
    expect(deleteButton.hasAttribute('disabled')).toBe(false);
    fireEvent.click(deleteButton);
    expect(requestDeletion).not.toHaveBeenCalled();
    expect(screen.getByText('Type lia.writes to confirm first.')).toBeTruthy();
    const field = screen.getByRole('textbox', { name: 'Type lia.writes to confirm' });
    expect(field.getAttribute('aria-invalid')).toBe('true');
  });

  it('refuses a different name and deletes once the username is typed', async () => {
    renderDialog();
    const field = await screen.findByRole('textbox', { name: 'Type lia.writes to confirm' });
    fireEvent.change(field, { target: { value: 'lia' } });
    fireEvent.click(screen.getByRole('button', { name: 'Delete in 14 days' }));
    expect(requestDeletion).not.toHaveBeenCalled();
    expect(screen.getByText('That isn’t lia.writes. Type the username exactly.')).toBeTruthy();
    fireEvent.change(field, { target: { value: ' lia.writes ' } });
    fireEvent.click(screen.getByRole('button', { name: 'Delete in 14 days' }));
    expect(requestDeletion).toHaveBeenCalledTimes(1);
  });

  it('asks to log in again instead of the field when the last log-in is old', async () => {
    renderDialog(false);
    expect(await screen.findByText('Log in again to confirm')).toBeTruthy();
    expect(screen.queryByRole('textbox')).toBeNull();
    expect(screen.queryByRole('button', { name: 'Delete in 14 days' })).toBeNull();
    expect(screen.getByRole('button', { name: 'Keep the account' })).toBeTruthy();
  });
});

describe('Delete now in the dialog', () => {
  const bothChoices = { canDeleteNow: true, isClosing: false };
  const username = { name: 'Type lia.writes to confirm' };

  it('is not there while the switch is off', async () => {
    renderDialog();
    await screen.findByRole('button', { name: 'Delete in 14 days' });
    expect(screen.queryByRole('button', { name: 'Delete now' })).toBeNull();
    expect(screen.queryByText(/no way back/)).toBeNull();
  });

  it('says there is no way back, offers a copy first and names what other people lose', async () => {
    renderDialog(true, bothChoices);
    expect(await screen.findByText(/^Now: .* no way back\.$/)).toBeTruthy();
    const copy = screen.getByRole('link', { name: 'Download a copy of the data first' });
    expect(copy.getAttribute('href')).toBe('/settings#download-my-data');
    expect(screen.getByText(/^2 classes stay without a teacher/)).toBeTruthy();
    expect(screen.getByText(/^1 space stays without an owner/)).toBeTruthy();
    expect(screen.queryByText(/contest/)).toBeNull();
  });

  it('asks for the username, then deletes', async () => {
    renderDialog(true, bothChoices);
    const button = await screen.findByRole('button', { name: 'Delete now' });
    fireEvent.click(button);
    expect(deleteNow).not.toHaveBeenCalled();
    expect(screen.getByText('Type lia.writes to confirm first.')).toBeTruthy();
    fireEvent.change(screen.getByRole('textbox', username), { target: { value: 'lia.writes' } });
    fireEvent.click(button);
    expect(deleteNow).toHaveBeenCalledWith('lia.writes');
    expect(requestDeletion).not.toHaveBeenCalled();
  });

  it('keeps the 14 days as what Enter does, because they can be undone', async () => {
    renderDialog(true, bothChoices);
    const field = await screen.findByRole('textbox', username);
    fireEvent.change(field, { target: { value: 'lia.writes' } });
    fireEvent.submit(field);
    expect(requestDeletion).toHaveBeenCalledTimes(1);
    expect(deleteNow).not.toHaveBeenCalled();
  });

  it('offers a closing account only Delete now', async () => {
    renderDialog(true, { canDeleteNow: true, isClosing: true });
    expect(await screen.findByRole('button', { name: 'Delete now' })).toBeTruthy();
    expect(screen.queryByRole('button', { name: /^Delete in/ })).toBeNull();
    expect(screen.queryByText(/^In 14 days/)).toBeNull();
  });

  it('does not say it failed when no answer came back', async () => {
    nowOutcome = { outcome: 'unavailable' };
    renderDialog(true, bothChoices);
    expect(
      await screen.findByText(
        'No answer came back. Reload the page to see if the account is deleted.',
      ),
    ).toBeTruthy();
  });
});
