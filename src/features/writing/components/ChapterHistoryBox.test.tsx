/** History's box in a recipe or a guide: a version without its boxes can't come back (S1-E3-18). */
import { screen } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import type { ChapterHistoryState } from '../hooks/useChapterHistory';

import { ChapterHistoryBox } from './ChapterHistoryBox';

const version = {
  id: 'version-1',
  createdAt: '2026-12-23T10:00:00Z',
  reason: 'autosave' as const,
  wordCount: 2,
};

/** Draws the box with that version picked. */
function renderBox(isMissingBoxes: boolean) {
  const history = {
    chosen: version,
    versions: [version],
    chosenText: { id: version.id, title: 'Soup', body: 'Boil it.', layoutFields: null },
    isShowingOnly: false,
    setShowingOnly: vi.fn(),
  } as unknown as ChapterHistoryState;
  renderWithProviders(
    <ChapterHistoryBox
      history={history}
      isPublished={false}
      isMissingBoxes={isMissingBoxes}
      isRestoring={false}
      restoreProblem={null}
      onRestore={vi.fn()}
    />,
    'en',
  );
}

describe('ChapterHistoryBox', () => {
  it('says why a version without boxes can’t come back, before anything changes', () => {
    renderBox(true);
    expect(screen.getByText(/has no boxes for this layout/)).toBeVisible();
    expect(screen.queryByRole('button', { name: 'Restore this version' })).toBeNull();
    // The words are still the writer's to copy.
    expect(screen.getByRole('button', { name: 'Copy its text' })).toBeVisible();
  });

  it('offers Restore for every other version', () => {
    renderBox(false);
    expect(screen.getByRole('button', { name: 'Restore this version' })).toBeVisible();
    expect(screen.queryByText(/has no boxes for this layout/)).toBeNull();
  });
});
