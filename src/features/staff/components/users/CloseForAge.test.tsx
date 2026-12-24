/**
 * Unit tests for "Close because of age" (S1-E2-32): when it is offered, the fixed words for the person,
 * and that a reason that can't be used yet sends nothing. The database refuses it too (pgTAP test 637).
 */
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { I18nextProvider } from 'react-i18next';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { registerModerationTranslations } from '@/features/moderation/registerModerationTranslations';
import { createI18n } from '@/lib/i18n';

import type { AgeClosingChoice } from '../../api/ageDecisions';
import type { AccountSummary } from '../../api/userManagement';
import { registerStaffTranslations } from '../../registerStaffTranslations';

import { CloseForAge } from './CloseForAge';

const closing = vi.hoisted(() => ({ choices: null as unknown, loadFailed: false }));
vi.mock('../../hooks/useAgeDecisions', () => ({ useAgeClosing: () => closing }));

const choices: AgeClosingChoice[] = [
  { reason: 'proof_missing', message: 'No proof came.', problem: 'proof_not_due' },
  { reason: 'date_false', message: 'The date is false.', problem: null },
  { reason: 'below_joining_age', message: 'Too young to join.', problem: null },
  { reason: 'parent_missing', message: 'No parent agreed.', problem: null },
];

const summary: AccountSummary = {
  userId: 'u1',
  handle: 'inkwolf',
  penName: null,
  joinedAt: '2026-10-01T10:00:00Z',
  status: 'age_check_failed',
  ageBand: '18_plus',
  ageCheckResult: 'failed',
  ageCheckedAt: null,
  ageCheckMethod: null,
  emailMasked: null,
  staffRoles: [],
  mayViewSanctions: true,
  mayAct: true,
  mayRevealEmail: true,
  mayReadAuditLog: false,
};

/** Draws the button for one account and gives back the recording act(). */
function draw(changes: Partial<AccountSummary> = {}) {
  const i18n = createI18n('en');
  registerStaffTranslations(i18n);
  registerModerationTranslations(i18n);
  const act = vi.fn(() => Promise.resolve());
  render(
    <I18nextProvider i18n={i18n}>
      <CloseForAge summary={{ ...summary, ...changes }} actions={{ act, isBusy: false }} />
    </I18nextProvider>,
  );
  return act;
}

/** The button that opens the form. */
const openButton = () => screen.queryByRole('button', { name: 'Close because of age' });

/** Writes the staff reason and presses the button that closes the account. */
function confirmWithReason() {
  fireEvent.change(screen.getByLabelText('Reason (required)'), { target: { value: 'Checked' } });
  fireEvent.click(screen.getByRole('button', { name: 'Close the account' }));
}

describe('CloseForAge', () => {
  beforeEach(() => {
    closing.choices = choices;
    closing.loadFailed = false;
  });

  it('opens on a reason that fits now, with its words, and sends both', async () => {
    const act = draw();
    fireEvent.click(openButton() as HTMLElement);
    expect(screen.getByLabelText('What we tell the person')).toHaveValue('The date is false.');
    fireEvent.change(screen.getByLabelText('Why'), { target: { value: 'below_joining_age' } });
    expect(screen.getByLabelText('What we tell the person')).toHaveValue('Too young to join.');
    expect(screen.getByText(/deleted after 30 days/)).toBeVisible();
    confirmWithReason();
    await waitFor(() =>
      expect(act).toHaveBeenCalledWith({
        kind: 'close_for_age',
        ageReason: 'below_joining_age',
        reason: 'Checked',
        messageToPerson: 'Too young to join.',
      }),
    );
  });

  it('says why a reason can’t be used yet, and sends nothing', () => {
    const act = draw();
    fireEvent.click(openButton() as HTMLElement);
    fireEvent.change(screen.getByLabelText('Why'), { target: { value: 'proof_missing' } });
    expect(screen.getByText(/still has time to send proof of age/)).toBeVisible();
    confirmWithReason();
    expect(act).not.toHaveBeenCalled();
  });

  it('needs words for the person', () => {
    const act = draw();
    fireEvent.click(openButton() as HTMLElement);
    fireEvent.change(screen.getByLabelText('What we tell the person'), { target: { value: ' ' } });
    confirmWithReason();
    expect(screen.getByText('Write the reason for the person first.')).toBeInTheDocument();
    expect(act).not.toHaveBeenCalled();
  });

  it('isn’t offered for a staff account, a closed one, or while it isn’t in use', () => {
    draw({ staffRoles: ['moderator'] });
    draw({ status: 'banned' });
    closing.choices = null;
    draw();
    expect(openButton()).toBeNull();
  });
});
