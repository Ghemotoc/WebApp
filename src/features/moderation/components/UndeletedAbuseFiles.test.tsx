/**
 * Tests for the line about suspected abuse images whose file is not deleted yet (story S1-E10-28;
 * Nora, SAFETY, 23 Dec 2026): it names only the case, stays while the file is there and goes with it.
 */
import { fireEvent, render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { AppProviders } from '@/app/AppProviders';
import { createI18n } from '@/lib/i18n';

import english from '../../../locales/en/moderation.json';
import { deleteWaitingAbuseFile, fetchUndeletedAbuseFiles } from '../api/abuseImage';
import { ModerationError } from '../api/moderationQueue';

import { UndeletedAbuseFiles } from './UndeletedAbuseFiles';

vi.mock('../api/abuseImage', () => ({
  deleteWaitingAbuseFile: vi.fn(),
  fetchUndeletedAbuseFiles: vi.fn(),
}));
vi.mock('@/features/account/hooks/useMyNames', () => ({ requireClient: async () => ({}) }));

const file = { evidenceId: 'e1', caseId: 'c1', caseReference: 'R-7', mayOpenCase: true };

beforeEach(() => {
  vi.mocked(deleteWaitingAbuseFile).mockReset();
  vi.mocked(fetchUndeletedAbuseFiles).mockReset();
});

/** Draws the line in English, for Today (no case) or one case. */
function showLine(caseId: string | null = null) {
  return render(
    <MemoryRouter>
      <AppProviders i18n={createI18n('en')}>
        <UndeletedAbuseFiles caseId={caseId} />
      </AppProviders>
    </MemoryRouter>,
  );
}

describe('the line about files that are not deleted yet', () => {
  it('links to the case and offers "Try again" on Today', async () => {
    vi.mocked(fetchUndeletedAbuseFiles).mockResolvedValue([file]);
    showLine();
    const link = await screen.findByRole('link', { name: 'Case R-7' });
    expect(link).toHaveAttribute('href', '/staff/moderation/cases/c1');
    expect(screen.getByRole('status')).toHaveTextContent(english.undeletedFiles.waiting_one);
    expect(screen.getByRole('button', { name: 'Try again, case R-7' })).toBeInTheDocument();
  });

  it('gives no link to a reviewer who may not open the case', async () => {
    vi.mocked(fetchUndeletedAbuseFiles).mockResolvedValue([{ ...file, mayOpenCase: false }]);
    showLine();
    expect(await screen.findByText('Case R-7')).toBeInTheDocument();
    expect(screen.queryByRole('link')).not.toBeInTheDocument();
  });

  it('disappears once the file is deleted, and says so', async () => {
    vi.mocked(fetchUndeletedAbuseFiles).mockResolvedValueOnce([file]).mockResolvedValue([]);
    vi.mocked(deleteWaitingAbuseFile).mockResolvedValue(undefined);
    showLine('c1');
    fireEvent.click(await screen.findByRole('button', { name: 'Try again, case R-7' }));
    expect(await screen.findByText(english.undeletedFiles.deleted)).toBeInTheDocument();
    expect(screen.queryByRole('button')).not.toBeInTheDocument();
    expect(vi.mocked(deleteWaitingAbuseFile).mock.calls[0]?.[1]).toBe('e1');
  });

  it('stays, with the reason, while the file is still there', async () => {
    vi.mocked(fetchUndeletedAbuseFiles).mockResolvedValue([file]);
    vi.mocked(deleteWaitingAbuseFile).mockRejectedValue(new ModerationError('file_not_deleted'));
    showLine();
    fireEvent.click(await screen.findByRole('button', { name: 'Try again, case R-7' }));
    expect(await screen.findByRole('alert')).toHaveTextContent(english.failures.file_not_deleted);
    expect(screen.getByRole('button', { name: 'Try again, case R-7' })).toBeInTheDocument();
  });

  it('shows nothing to staff whom the database refuses', async () => {
    vi.mocked(fetchUndeletedAbuseFiles).mockRejectedValue(new ModerationError('not_allowed'));
    showLine();
    await vi.waitFor(() => expect(fetchUndeletedAbuseFiles).toHaveBeenCalled());
    expect(screen.queryByRole('status')).not.toBeInTheDocument();
    expect(screen.queryByRole('alert')).not.toBeInTheDocument();
  });
});
