/**
 * Tests for the reading level's bar (S1-E20-23): what is left to the next level, in the member's
 * own words, and only on their own profile.
 */
import { screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import type { ProfileReaderLevel } from '../api/readerLevel';
import { ReaderLevelProgressBar } from './ReaderLevelProgressBar';

/** A Bookworm who looks at their own profile. */
const ownBookworm: ProfileReaderLevel = {
  level: 'bookworm',
  chaptersRead: 300,
  storiesFinished: 12,
  isShown: true,
  isOwn: true,
};

/** Draws the bar in a language. */
function renderBar(reading: Partial<ProfileReaderLevel>, language: 'en' | 'ro' = 'en') {
  renderWithProviders(
    <ReaderLevelProgressBar reading={{ ...ownBookworm, ...reading }} name="Lia Scrie" />,
    language,
  );
}

describe('ReaderLevelProgressBar', () => {
  it('says how many stories are left to the next level', async () => {
    renderBar({});
    expect(
      await screen.findByText('Finish 28 more stories to reach the next level.'),
    ).toBeInTheDocument();
  });

  it('uses the form for one story', async () => {
    renderBar({ storiesFinished: 39 });
    expect(
      await screen.findByText('Finish 1 more story to reach the next level.'),
    ).toBeInTheDocument();
  });

  it('counts chapters for the first two levels', async () => {
    renderBar({ level: 'new_reader', chaptersRead: 12 });
    expect(
      await screen.findByText('Read 38 more chapters to reach the next level.'),
    ).toBeInTheDocument();
  });

  it('never says less than one is left', async () => {
    renderBar({ level: 'new_reader', chaptersRead: 51 });
    expect(
      await screen.findByText('Read 1 more chapter to reach the next level.'),
    ).toBeInTheDocument();
  });

  it('uses the Romanian form for 20 and more', async () => {
    renderBar({}, 'ro');
    expect(
      await screen.findByText('Mai termină 28 de povești ca să ajungi la nivelul următor.'),
    ).toBeInTheDocument();
  });

  it('shows another person the bar without the line', async () => {
    renderBar({ isOwn: false });
    expect(await screen.findByRole('progressbar')).toBeInTheDocument();
    expect(screen.queryByText(/to reach the next level/)).not.toBeInTheDocument();
  });
});
