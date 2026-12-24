/**
 * Unit tests for a banned person's deletion on the data request's page: which buttons show at each step,
 * and that a change needs a note (S1-E13-11). The database checks every step again (pgTAP test 624).
 */
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { I18nextProvider } from 'react-i18next';
import { describe, expect, it, vi } from 'vitest';

import { createI18n } from '@/lib/i18n';

import type { BannedDeletion } from '../../api/bannedDeletion';

import { DataRequestBannedDeletion } from './DataRequestBannedDeletion';

/** A request nobody has planned yet, with nothing to check. */
const notPlanned: BannedDeletion = {
  checks: [],
  waits: [],
  mayAct: true,
  isPlanned: false,
  deleteAfter: null,
  letterSentAt: null,
  copyOpenedAt: null,
  contentDeletedAt: null,
  completedAt: null,
};

/** The same request once it is planned and the letter has left. */
const planned: BannedDeletion = {
  ...notPlanned,
  isPlanned: true,
  deleteAfter: '2027-01-06T10:00:00Z',
  letterSentAt: '2026-12-23T10:05:00Z',
};

/** Renders the panel in English and returns the change() it calls. */
function showPanel(deletion: BannedDeletion | null) {
  const change = vi.fn(() => Promise.resolve());
  const state = {
    deletion,
    isLoading: false,
    loadFailed: false,
    change,
    isChanging: false,
    changeFailure: null,
  };
  render(
    <I18nextProvider i18n={createI18n('en')}>
      <DataRequestBannedDeletion state={state} />
    </I18nextProvider>,
  );
  return change;
}

/** The names of the buttons on the panel. */
function buttonNames(): (string | null)[] {
  return screen.queryAllByRole('button').map((button) => button.textContent);
}

describe('a banned person’s deletion on the data request (S1-E13-11)', () => {
  it('shows nothing when the account isn’t banned', () => {
    showPanel(null);
    expect(screen.queryByRole('region')).toBeNull();
  });

  it('plans it only with a note', async () => {
    const change = showPanel(notPlanned);
    fireEvent.click(screen.getByRole('button', { name: 'Plan the deletion' }));
    fireEvent.click(screen.getByRole('button', { name: 'Plan it and send the letter' }));
    expect(change).not.toHaveBeenCalled();
    fireEvent.change(screen.getByLabelText('What was checked'), {
      target: { value: 'Wrote from the address of the account.' },
    });
    fireEvent.click(screen.getByRole('button', { name: 'Plan it and send the letter' }));
    await waitFor(() =>
      expect(change).toHaveBeenCalledWith('plan', 'Wrote from the address of the account.'),
    );
  });

  it('can’t be planned while a case about a child is undecided', () => {
    showPanel({ ...notPlanned, checks: ['case_open'] });
    expect(screen.getByText(/Decide it first/)).toBeInTheDocument();
    expect(buttonNames()).toEqual([]);
  });

  it('shows the day and can be stopped; it is hurried only once the copy was opened', () => {
    showPanel(planned);
    expect(screen.getByText('6 January 2027')).toBeInTheDocument();
    expect(buttonNames()).toEqual(['Stop the deletion']);
  });

  it('offers to delete tonight after the copy was opened', () => {
    showPanel({ ...planned, copyOpenedAt: '2026-12-23T12:00:00Z' });
    expect(buttonNames()).toEqual(['Stop the deletion', 'Delete tonight']);
  });

  it('says what waits, and offers nothing once the content is gone', () => {
    showPanel({ ...planned, contentDeletedAt: '2027-01-07T01:15:00Z', waits: ['appeal'] });
    expect(screen.getByText(/An appeal is open/)).toBeInTheDocument();
    expect(buttonNames()).toEqual([]);
  });

  it('gives no button to staff who may not act', () => {
    showPanel({ ...notPlanned, mayAct: false, checks: ['safeguarding'], waits: ['safeguarding'] });
    expect(screen.getByText('Another staff member handles this deletion.')).toBeInTheDocument();
    expect(buttonNames()).toEqual([]);
  });
});
