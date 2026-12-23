/**
 * Unit tests for the form under an account action: a ban needs the reason in words for the person
 * (S1-E13-14; Laura, LEGAL, 23 Dec 2026; DSA art. 17). The database refuses it too (pgTAP test 618).
 */
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { I18nextProvider } from 'react-i18next';
import { describe, expect, it, vi } from 'vitest';

import { registerModerationTranslations } from '@/features/moderation/registerModerationTranslations';
import { createI18n } from '@/lib/i18n';

import { registerStaffTranslations } from '../../registerStaffTranslations';

import { AccountActionForm, type AccountActionKind } from './AccountActionForm';

/** Renders the form in English, fills in the staff reason and presses the confirm button. */
function pressConfirm(kind: AccountActionKind, confirmLabel: RegExp) {
  const i18n = createI18n('en');
  registerStaffTranslations(i18n);
  registerModerationTranslations(i18n);
  const onDo = vi.fn(() => Promise.resolve());
  render(
    <I18nextProvider i18n={i18n}>
      <AccountActionForm kind={kind} isBusy={false} onDo={onDo} onCancel={() => undefined} />
    </I18nextProvider>,
  );
  fireEvent.change(screen.getByLabelText(/reason/i), { target: { value: 'Repeated threats' } });
  const confirm = screen.getByRole('button', { name: confirmLabel });
  fireEvent.click(confirm);
  return { onDo, confirm };
}

describe('AccountActionForm', () => {
  it('a ban without words for the person says what is missing and sends nothing', async () => {
    const { onDo, confirm } = pressConfirm('ban', /ban|close/i);
    const field = screen.getByLabelText('What we tell the person');
    expect(await screen.findByText('Write the reason for the person first.')).toBeInTheDocument();
    expect(field).toHaveFocus();
    expect(onDo).not.toHaveBeenCalled();
    // With the words it goes, and they travel with it.
    fireEvent.change(field, { target: { value: 'Threats on 20 December.' } });
    fireEvent.click(confirm);
    await waitFor(() =>
      expect(onDo).toHaveBeenCalledWith({
        kind: 'ban',
        reason: 'Repeated threats',
        messageToPerson: 'Threats on 20 December.',
      }),
    );
  });

  it('a warning still goes without them', async () => {
    const { onDo } = pressConfirm('warning', /warn/i);
    await waitFor(() => expect(onDo).toHaveBeenCalledTimes(1));
  });
});
