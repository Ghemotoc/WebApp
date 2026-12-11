/**
 * Tests for "Delete the account?" (story S1-E13-03; board J17, NEWLOOK-12b).
 * Proves the bundle's done-when line: pressing "Delete in 14 days" before the username is typed
 * says what is missing beside the field and deletes nothing; a wrong name says so too; the
 * username itself asks for the deletion; an old log-in shows "Log in again to confirm" instead of
 * the field.
 */
import { fireEvent, screen } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import { DeleteAccountDialog } from './DeleteAccountDialog';

/** The deletion request the dialog sends, watched by the tests. */
const requestDeletion = vi.fn();

vi.mock('../hooks/useAccountDeletion', () => ({
  useRequestAccountDeletion: () => ({
    mutate: requestDeletion,
    isPending: false,
    isError: false,
    data: undefined,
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
});

/**
 * Draws the dialog in English.
 *
 * @param signedInRecently - whether the last log-in is fresh
 */
function renderDialog(signedInRecently = true) {
  renderWithProviders(
    <DeleteAccountDialog
      isOpen
      deletionDays={14}
      signedInRecently={signedInRecently}
      onClose={() => undefined}
    />,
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
