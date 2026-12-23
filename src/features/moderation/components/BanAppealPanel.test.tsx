/**
 * Unit tests for "Appeal by email" on a banned account (S1-E10-30): when staff can record one, that an
 * empty field is named and focused, and what is sent. The database checks every step (pgTAP test 639).
 */
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { I18nextProvider } from 'react-i18next';
import { describe, expect, it, vi } from 'vitest';

import { createI18n } from '@/lib/i18n';

import type { BanAppeal, BanAppealFailure, EmailedAppeal } from '../api/banAppeal';
import { registerModerationTranslations } from '../registerModerationTranslations';

import { BanAppealPanel } from './BanAppealPanel';

/** A ban the person was told about, with nothing appealed yet. */
const noAppeal: BanAppeal = {
  decidedOn: '2026-12-23',
  appealUntil: '2027-06-23',
  hasEmail: true,
  appeal: null,
};

/** Renders the panel in English and returns the record() it calls. */
function showPanel(banAppeal: BanAppeal | null, recordFailure: BanAppealFailure | null = null) {
  const record = vi.fn<(appeal: EmailedAppeal) => Promise<string>>(() =>
    Promise.resolve('A-000123'),
  );
  const i18n = createI18n('en');
  registerModerationTranslations(i18n);
  const state = {
    banAppeal,
    loadFailure: null,
    record,
    isRecording: false,
    recordedReference: null,
    recordFailure,
  };
  render(
    <I18nextProvider i18n={i18n}>
      <BanAppealPanel state={state} />
    </I18nextProvider>,
  );
  return record;
}

describe('an appeal that came by email, on a banned account (S1-E10-30)', () => {
  it('names the last day to appeal, and sends the day and the person’s words', async () => {
    const record = showPanel(noAppeal);
    expect(screen.getByText('23 June 2027')).toBeVisible();
    fireEvent.click(screen.getByRole('button', { name: 'Record an appeal' }));
    fireEvent.change(screen.getByLabelText('Day the email arrived'), {
      target: { value: '2027-01-04' },
    });
    fireEvent.change(screen.getByLabelText('Message from the person'), {
      target: { value: ' It was one link. ' },
    });
    fireEvent.click(screen.getByRole('button', { name: 'Record the appeal' }));
    expect(record).toHaveBeenCalledWith({ receivedOn: '2027-01-04', message: 'It was one link.' });
    // The form closes once it is saved.
    await waitFor(() => expect(screen.queryByLabelText('Message from the person')).toBeNull());
  });

  it('says what is missing and puts the focus there', () => {
    const record = showPanel(noAppeal);
    fireEvent.click(screen.getByRole('button', { name: 'Record an appeal' }));
    fireEvent.click(screen.getByRole('button', { name: 'Record the appeal' }));
    expect(record).not.toHaveBeenCalled();
    expect(screen.getByText('Choose the day the email arrived.')).toBeVisible();
    expect(screen.getByText('Paste the message.')).toBeVisible();
    expect(screen.getByLabelText('Day the email arrived')).toHaveFocus();
  });

  it('shows an open appeal instead of a second form', () => {
    showPanel({
      ...noAppeal,
      appeal: { reference: 'A-000123', status: 'open', sentOn: '2027-01-04' },
    });
    expect(screen.getByText('Appeal A-000123, received 4 January 2027')).toBeVisible();
    expect(screen.queryByRole('button')).toBeNull();
  });

  it('has nothing to record before the person is told about the ban', () => {
    showPanel({ ...noAppeal, decidedOn: null, appealUntil: null });
    expect(screen.getByText(/An appeal can’t be recorded yet/)).toBeVisible();
    expect(screen.queryByRole('button')).toBeNull();
  });

  it('says that the answer goes by hand when the address is deleted, and why a refusal came', () => {
    showPanel({ ...noAppeal, hasEmail: false }, 'too_late');
    expect(screen.getByText(/sent by hand from the support mailbox/)).toBeVisible();
    expect(screen.getByText(/arrived after the last day to appeal/)).toBeVisible();
  });
});
