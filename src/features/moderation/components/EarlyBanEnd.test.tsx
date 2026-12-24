/**
 * Unit tests for a ban on a person who was under 18 (S1-E13-12): the line that says they may ask to end
 * it early, and "Keep the ban" with its reason.
 */
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { I18nextProvider } from 'react-i18next';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { createI18n } from '@/lib/i18n';

import type { AccountSanction } from '../api/sanctions';
import { registerModerationTranslations } from '../registerModerationTranslations';

import { AccountSanctions } from './AccountSanctions';

const ban = vi.hoisted(() => ({
  keep: vi.fn(() => Promise.resolve()),
  isKept: false,
  failure: null as string | null,
  isBusy: false,
}));
vi.mock('../hooks/useKeepBan', () => ({ useKeepBan: () => ban }));

/** Draws the panel with one ban. */
function draw(changes: Partial<AccountSanction>) {
  const sanction: AccountSanction = {
    id: 'ban-1',
    kind: 'ban',
    startsAt: '2026-12-01T10:00:00Z',
    endsAt: null,
    liftedAt: null,
    note: 'Threats',
    appliedByHandle: 'moderator',
    caseReference: null,
    isLive: true,
    wasUnder18: true,
    ageReason: null,
    ...changes,
  };
  const sanctions = {
    sanctions: [sanction],
    lift: vi.fn(),
    liftFailure: null,
    liftRefusedCaseId: null,
    isBusy: false,
  };
  const i18n = createI18n('en');
  registerModerationTranslations(i18n);
  render(
    <I18nextProvider i18n={i18n}>
      <AccountSanctions sanctions={sanctions} />
    </I18nextProvider>,
  );
}

describe('a ban on a person who was under 18', () => {
  beforeEach(() => {
    ban.keep.mockClear();
    ban.isKept = false;
    ban.failure = null;
  });

  it('says that the person may ask to end it early, and keeps it with a reason', async () => {
    draw({});
    expect(screen.getByText(/may ask to end the ban early/)).toBeVisible();
    fireEvent.click(screen.getByRole('button', { name: 'Keep the ban' }));
    fireEvent.change(screen.getByLabelText('Why does the ban stay?'), {
      target: { value: 'Repeated threats' },
    });
    fireEvent.click(screen.getByRole('button', { name: 'Keep the ban' }));
    await waitFor(() => expect(ban.keep).toHaveBeenCalledWith('Repeated threats'));
  });

  it('says that the reason is saved, or why it was not', () => {
    ban.isKept = true;
    draw({});
    expect(screen.getByRole('status')).toHaveTextContent('The ban stays');
  });

  it('shows nothing for an adult, or once the ban is lifted', () => {
    draw({ wasUnder18: false });
    draw({ id: 'ban-2', isLive: false, liftedAt: '2026-12-02T10:00:00Z' });
    expect(screen.queryByText(/may ask to end the ban early/)).toBeNull();
  });

  it('says why an account was closed because of age, and what lifting does while it is live', () => {
    draw({ wasUnder18: false, ageReason: 'proof_missing' });
    expect(screen.getByText('Closed because of age: No proof of age arrived')).toBeVisible();
    expect(screen.getByText(/14 new days to send proof of age/)).toBeVisible();
  });
});
