/**
 * Tests for the reversed decisions on Today (story S1-E10-29): one link for each, nothing for staff
 * without the safeguarding permission, and a message when the read fails.
 */
import { render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { AppProviders } from '@/app/AppProviders';
import { createI18n } from '@/lib/i18n';

import english from '../../../locales/en/moderation.json';
import { fetchOpenReversals } from '../api/abuseImageReversal';
import { ModerationError } from '../api/moderationQueue';

import { OpenReversals } from './OpenReversals';

vi.mock('../api/abuseImageReversal', () => ({ fetchOpenReversals: vi.fn() }));
vi.mock('@/features/account/hooks/useMyNames', () => ({ requireClient: async () => ({}) }));

beforeEach(() => {
  vi.mocked(fetchOpenReversals).mockReset();
});

/** Draws the lines in English. */
function showLines() {
  return render(
    <MemoryRouter>
      <AppProviders i18n={createI18n('en')}>
        <OpenReversals />
      </AppProviders>
    </MemoryRouter>,
  );
}

describe('reversed decisions on Today', () => {
  it('links each one to its place on the case', async () => {
    vi.mocked(fetchOpenReversals).mockResolvedValue([
      { caseId: 'c1', caseReference: 'R-7', task: 'confirm' },
      { caseId: 'c2', caseReference: 'R-8', task: 'police' },
    ]);
    showLines();
    const link = await screen.findByRole('link', {
      name: 'Case R-7: confirm that the decision is reversed',
    });
    expect(link).toHaveAttribute('href', '/staff/moderation/cases/c1#reverse-decision');
    expect(
      screen.getByRole('link', {
        name: 'Case R-8: tell the police today that the decision changed',
      }),
    ).toBeInTheDocument();
  });

  it('shows nothing to staff whom the database refuses', async () => {
    vi.mocked(fetchOpenReversals).mockRejectedValue(new ModerationError('not_allowed'));
    showLines();
    await vi.waitFor(() => expect(fetchOpenReversals).toHaveBeenCalled());
    expect(screen.queryByRole('alert')).not.toBeInTheDocument();
  });

  it('says when the list could not be read', async () => {
    vi.mocked(fetchOpenReversals).mockRejectedValue(new ModerationError('unreachable'));
    showLines();
    expect(await screen.findByRole('alert')).toHaveTextContent(english.reversal.openFailed);
  });
});
