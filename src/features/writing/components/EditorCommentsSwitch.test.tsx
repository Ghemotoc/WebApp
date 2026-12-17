/**
 * Tests for Comments in the chapter editor's Chapter settings (Robert, 13 Dec 2026).
 * Proves: the switch shows the story's own value and says it applies to every chapter; pressing
 * it saves only comments_enabled through update_my_story(); a failed save says so in plain words.
 * Who runs it: `npm test` (Vitest).
 */
import { fireEvent, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import type { MyStory } from '../api/stories';

import { EditorCommentsSwitch } from './EditorCommentsSwitch';

/** The database call the switch makes, watched by the tests. */
const rpc = vi.fn();

vi.mock('@/features/account/hooks/useMyNames', () => ({
  requireClient: async () => ({ rpc }),
}));

vi.mock('@/features/auth/hooks/useSession', () => ({
  useSession: () => ({ userId: 'writer-1', isKnown: true }),
}));

/** A story with only the fields the switch reads filled in. */
function storyWith(commentsEnabled: boolean): MyStory {
  return { slug: 'harta-noptii', commentsEnabled, commentsPausedUntil: null } as MyStory;
}

beforeEach(() => rpc.mockReset());

describe('EditorCommentsSwitch', () => {
  it('shows the story value and says it is for every chapter', () => {
    renderWithProviders(<EditorCommentsSwitch story={storyWith(true)} />, 'en');
    const commentsSwitch = screen.getByRole('switch', { name: 'Comments' });
    expect(commentsSwitch).toHaveAttribute('aria-checked', 'true');
    expect(commentsSwitch).toHaveAccessibleDescription(/Applies to every chapter/);
  });

  it('turns comments off by saving only that one setting', async () => {
    rpc.mockResolvedValue({ data: { outcome: 'ok' }, error: null });
    renderWithProviders(<EditorCommentsSwitch story={storyWith(true)} />, 'en');
    fireEvent.click(screen.getByRole('switch', { name: 'Comments' }));
    await waitFor(() =>
      expect(rpc).toHaveBeenCalledWith('update_my_story', {
        story_slug: 'harta-noptii',
        changes: { comments_enabled: false },
      }),
    );
  });

  it('says so when the save fails', async () => {
    rpc.mockResolvedValue({ data: null, error: { message: 'offline' } });
    renderWithProviders(<EditorCommentsSwitch story={storyWith(false)} />, 'en');
    fireEvent.click(screen.getByRole('switch', { name: 'Comments' }));
    expect(await screen.findByRole('alert')).toHaveTextContent(
      'Couldn’t save the comments setting',
    );
    expect(screen.getByRole('switch', { name: 'Comments' })).toHaveAttribute(
      'aria-checked',
      'false',
    );
  });
});
