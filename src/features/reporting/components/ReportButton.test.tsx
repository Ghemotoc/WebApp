/**
 * Tests the Report button with its dialog: the screen behind it hears when a report has arrived,
 * also when the dialog was closed before that (S1-E3-24, first reader requests).
 *
 * What it replaces: the session (somebody is signed in), the client and the call to the database.
 */
import { fireEvent, screen, waitFor } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { beforeAll, beforeEach, describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import { sendReport, type ReportReceipt } from '../api/reports';

import { ReportButton } from './ReportButton';

vi.mock('@/features/auth/hooks/useSession', () => ({
  useSession: () => ({ userId: 'member-1', isKnown: true }),
}));
vi.mock('@/features/account/hooks/useMyNames', () => ({ requireClient: async () => ({}) }));
vi.mock('@/features/safety/components/SafetyContactsBlock', () => ({
  SafetyContactsBlock: () => null,
}));
vi.mock('../api/reports', async (original) => ({
  ...(await original<typeof import('../api/reports')>()),
  sendReport: vi.fn(),
}));

// jsdom has no modal dialogs: open and close by the attribute, and say so, as the browser does.
beforeAll(() => {
  HTMLDialogElement.prototype.showModal = function showModal(this: HTMLDialogElement) {
    this.setAttribute('open', '');
  };
  HTMLDialogElement.prototype.close = function close(this: HTMLDialogElement) {
    this.removeAttribute('open');
    this.dispatchEvent(new Event('close'));
  };
});

/** Opens the dialog, picks the first reason and presses Send report. */
async function sendOne() {
  fireEvent.click(screen.getByRole('button', { name: /report/i }));
  const reasons = await screen.findAllByRole('radio');
  fireEvent.click(reasons[0] as HTMLElement);
  fireEvent.click(screen.getByRole('button', { name: 'Send report' }));
  await waitFor(() => expect(sendReport).toHaveBeenCalled());
}

describe('the Report button', () => {
  beforeEach(() => vi.mocked(sendReport).mockReset());

  it('tells the screen again when a report arrives after the dialog was closed', async () => {
    // Step 1: the database answers only when the test says so.
    let arrive: (receipt: ReportReceipt) => void = () => undefined;
    vi.mocked(sendReport).mockReturnValue(new Promise((resolve) => (arrive = resolve)));
    const onClosed = vi.fn();
    renderWithProviders(
      <MemoryRouter>
        <ReportButton
          itemType="chapter"
          itemReference="a"
          itemLabel="The lift"
          onClosed={onClosed}
        />
      </MemoryRouter>,
      'en',
    );
    await sendOne();

    // Step 2: the reader closes the dialog while the report is on its way.
    fireEvent.click(screen.getByRole('button', { name: 'Close' }));
    await waitFor(() => expect(onClosed).toHaveBeenCalled());
    const callsAtClosing = onClosed.mock.calls.length;

    // Step 3: the report arrives, so the screen has to ask its questions again.
    arrive({ reference: 'R-1', receivedAt: '2027-01-02T09:00:00Z' } as ReportReceipt);
    await waitFor(() => expect(onClosed.mock.calls.length).toBeGreaterThan(callsAtClosing));
  });

  it('says nothing to the screen while the confirmation is still open', async () => {
    vi.mocked(sendReport).mockResolvedValue({
      reference: 'R-2',
      receivedAt: '2027-01-02T09:00:00Z',
    } as ReportReceipt);
    const onClosed = vi.fn();
    renderWithProviders(
      <MemoryRouter>
        <ReportButton
          itemType="chapter"
          itemReference="a"
          itemLabel="The lift"
          onClosed={onClosed}
        />
      </MemoryRouter>,
      'en',
    );
    await sendOne();
    expect(await screen.findByText(/R-2/)).toBeVisible();
    expect(onClosed).not.toHaveBeenCalled();
  });
});
