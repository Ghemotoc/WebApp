/**
 * Tests for the line about link pictures that are not deleted yet (story S1-E10-45; Nora, SAFETY,
 * 1 Jan 2027): it gives the number, and nothing shows at 0 or to staff without the permission.
 */
import { render, screen } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { AppProviders } from '@/app/AppProviders';
import { createI18n } from '@/lib/i18n';

import english from '../../../locales/en/moderation.json';
import { ModerationError } from '../api/moderationQueue';
import { fetchWaitingLinkPictures } from '../api/waitingLinkPictures';

import { WaitingLinkPictures } from './WaitingLinkPictures';

vi.mock('../api/waitingLinkPictures', () => ({ fetchWaitingLinkPictures: vi.fn() }));
vi.mock('@/features/account/hooks/useMyNames', () => ({ requireClient: async () => ({}) }));

beforeEach(() => {
  vi.mocked(fetchWaitingLinkPictures).mockReset();
});

/** Draws the line in English. */
function showLine() {
  return render(
    <AppProviders i18n={createI18n('en')}>
      <WaitingLinkPictures />
    </AppProviders>,
  );
}

describe('the line about link pictures that are not deleted yet', () => {
  it('speaks of one picture', async () => {
    vi.mocked(fetchWaitingLinkPictures).mockResolvedValue(1);
    showLine();
    expect(await screen.findByRole('status')).toHaveTextContent(
      english.waitingLinkPictures.waiting_one,
    );
  });

  it('gives the number of several pictures', async () => {
    vi.mocked(fetchWaitingLinkPictures).mockResolvedValue(3);
    showLine();
    expect(await screen.findByRole('status')).toHaveTextContent(/^3 old link pictures/);
  });

  it.each([
    ['nothing waits', () => vi.mocked(fetchWaitingLinkPictures).mockResolvedValue(0)],
    [
      'the database refuses',
      () =>
        vi.mocked(fetchWaitingLinkPictures).mockRejectedValue(new ModerationError('not_allowed')),
    ],
  ])('shows nothing when %s', async (_name, answer) => {
    answer();
    showLine();
    await vi.waitFor(() => expect(fetchWaitingLinkPictures).toHaveBeenCalled());
    expect(screen.queryByRole('status')).not.toBeInTheDocument();
    expect(screen.queryByRole('alert')).not.toBeInTheDocument();
  });

  it('says so when the number can not be read', async () => {
    vi.mocked(fetchWaitingLinkPictures).mockRejectedValue(new ModerationError('unreachable'));
    showLine();
    expect(await screen.findByRole('alert')).toHaveTextContent(english.waitingLinkPictures.failed);
  });
});
