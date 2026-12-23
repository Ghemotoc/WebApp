/**
 * Tests for what the page says once "Sexual image of a minor" is done (story S1-E10-18, REPORT-1;
 * Nora, SAFETY, 23 Dec 2026): it never says a staff account is closed while it is still open, nor
 * that the picture is gone while its file is still there (S1-E10-27).
 */
import { fireEvent, render, screen } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { AppProviders } from '@/app/AppProviders';
import { createI18n } from '@/lib/i18n';
import type { AbuseImageOutcome } from '@/schemas/abuseImage';

import english from '../../../locales/en/moderation.json';
import { deleteAbuseImageFile } from '../api/abuseImage';
import { ModerationError } from '../api/moderationQueue';
import { registerModerationTranslations } from '../registerModerationTranslations';

import { AbuseImageDoneNotice } from './AbuseImageDoneNotice';

vi.mock('../api/abuseImage', () => ({ deleteAbuseImageFile: vi.fn() }));
vi.mock('@/features/account/hooks/useMyNames', () => ({ requireClient: async () => ({}) }));

const file = { bucket: 'avatars', path: 'a/1.png' };

beforeEach(() => {
  vi.mocked(deleteAbuseImageFile).mockReset();
});

/** Draws the notice in English; the staff texts arrive with their pages, so the test adds them. */
function showNotice(outcome: AbuseImageOutcome | null) {
  const i18n = createI18n('en');
  registerModerationTranslations(i18n);
  render(
    <AppProviders i18n={i18n}>
      <AbuseImageDoneNotice outcome={outcome} />
    </AppProviders>,
  );
}

describe('the notice after "Sexual image of a minor"', () => {
  it('says the account is closed for a member', () => {
    showNotice({ accountClosed: true, uploaderIsStaff: false, undeletedFile: null });
    expect(screen.getByRole('status')).toHaveTextContent(english.abuseStep.done);
  });

  it('says a staff account is still open', () => {
    showNotice({ accountClosed: false, uploaderIsStaff: true, undeletedFile: null });
    expect(screen.getByRole('status')).toHaveTextContent(english.abuseStep.doneStaff);
    expect(screen.queryByText(english.abuseStep.done)).not.toBeInTheDocument();
  });

  it('says a member’s account is still open when this person may not close it', () => {
    showNotice({ accountClosed: false, uploaderIsStaff: false, undeletedFile: null });
    expect(screen.getByRole('status')).toHaveTextContent(english.abuseStep.doneOpen);
    expect(screen.queryByText(english.abuseStep.done)).not.toBeInTheDocument();
  });

  it('shows nothing before the step is done', () => {
    showNotice(null);
    expect(screen.queryByRole('status')).not.toBeInTheDocument();
  });

  it('says the file is not deleted yet, and says so again when "Try again" fails', async () => {
    vi.mocked(deleteAbuseImageFile).mockRejectedValue(new ModerationError('file_not_deleted'));
    showNotice({ accountClosed: true, uploaderIsStaff: false, undeletedFile: file });
    expect(screen.getByRole('status')).toHaveTextContent(english.abuseStep.fileKept);
    expect(screen.queryByText(english.abuseStep.done)).not.toBeInTheDocument();
    fireEvent.click(screen.getByRole('button', { name: english.abuseStep.tryAgain }));
    expect(await screen.findByRole('alert')).toHaveTextContent(english.failures.file_not_deleted);
    expect(screen.getByRole('status')).toHaveTextContent(english.abuseStep.fileKept);
  });

  it('says the picture is gone once "Try again" deleted the file', async () => {
    vi.mocked(deleteAbuseImageFile).mockResolvedValue(undefined);
    showNotice({ accountClosed: false, uploaderIsStaff: true, undeletedFile: file });
    expect(screen.getByRole('status')).toHaveTextContent(english.abuseStep.fileKeptStaff);
    fireEvent.click(screen.getByRole('button', { name: english.abuseStep.tryAgain }));
    expect(await screen.findByText(english.abuseStep.doneStaff)).toBeInTheDocument();
    expect(vi.mocked(deleteAbuseImageFile).mock.calls[0]?.[1]).toEqual(file);
    expect(screen.queryByRole('button')).not.toBeInTheDocument();
  });
});
