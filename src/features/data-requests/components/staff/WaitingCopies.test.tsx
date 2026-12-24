/**
 * Unit tests for the list of data copies that wait for a staff check (S1-E13-13): what each row says and
 * where it leads, how late it is, and that nothing shows when nothing waits. The database decides who
 * sees which copy (pgTAP test 638).
 */
import { render, screen } from '@testing-library/react';
import { I18nextProvider } from 'react-i18next';
import { MemoryRouter } from 'react-router';
import { describe, expect, it, vi } from 'vitest';

import { createI18n } from '@/lib/i18n';

import type { WaitingCopy } from '../../api/waitingCopies';
import { urgencyOf } from '../../lib/dataRequestDates';

import { WaitingCopies } from './WaitingCopies';

const answer = vi.hoisted(() => ({ value: { copies: [] as unknown[], loadFailed: false } }));
vi.mock('../../hooks/useWaitingCopies', () => ({ useWaitingCopies: () => answer.value }));

/** Renders the list in English with these copies. */
function showList(copies: WaitingCopy[], loadFailed = false) {
  answer.value = { copies, loadFailed };
  return render(
    <MemoryRouter>
      <I18nextProvider i18n={createI18n('en')}>
        <WaitingCopies />
      </I18nextProvider>
    </MemoryRouter>,
  );
}

const asked: WaitingCopy = {
  userId: 'u1',
  handle: 'inkwolf',
  checks: ['email_not_confirmed'],
  owedFor: 'request',
  requestId: 'r1',
  requestReference: 'D-000012',
  dueOn: '2020-01-05',
};

describe('WaitingCopies (S1-E13-13)', () => {
  it('says whose copy waits, what to check, why it is due and that it is late', () => {
    showList([asked]);
    const section = screen.getByRole('region', { name: 'Data copies that wait for a check' });
    expect(section).toHaveTextContent('The address was never confirmed');
    expect(section).toHaveTextContent('5 January 2020');
    expect(section).toHaveTextContent('Overdue');
    expect(screen.getByRole('link', { name: 'Open the account of @inkwolf' })).toHaveAttribute(
      'href',
      '/staff/users/u1',
    );
    expect(screen.getByRole('link', { name: 'Data request D-000012' })).toHaveAttribute(
      'href',
      '/staff/data-requests/r1',
    );
  });

  it('names the request without a link for a role that can’t open it', () => {
    showList([{ ...asked, requestId: null }]);
    expect(screen.getByText('Data request D-000012')).toBeVisible();
    expect(screen.getAllByRole('link')).toHaveLength(1);
  });

  it('draws nothing when nothing waits, and an error when the list fails', () => {
    expect(showList([]).container).toBeEmptyDOMElement();
    showList([], true);
    expect(screen.getByRole('alert')).toHaveTextContent('Couldn’t load the copies that wait');
  });

  it('counts the days as the database does for a data request', () => {
    const urgencies = ['2026-12-22', '2026-12-25', '2026-12-30', '2026-12-31'].map((day) =>
      urgencyOf(day, '2026-12-23'),
    );
    expect(urgencies).toEqual(['overdue', 'alert', 'reminder', 'on_time']);
  });
});
