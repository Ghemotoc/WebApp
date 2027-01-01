/**
 * Tests for "In numbers" on a profile (S1-E20-02, board R4-SmallNumbers): readers see a number
 * from the first one on, and members see their own numbers exactly.
 *
 * Who runs it: `npm test`. What it calls: ProfileStats, with its two reads replaced.
 */
import { screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import type { WriterProfile } from '../api/writerProfile';

import { ProfileStats } from './ProfileStats';

const totals = vi.hoisted(() => ({ followers: 0, following: 0 }));

vi.mock('../hooks/useFollow', () => ({
  useFollow: () => ({ state: { followerCount: totals.followers } }),
}));
vi.mock('../hooks/useProfileActivity', () => ({
  useProfileActivity: () => ({ data: { following: totals.following } }),
}));
vi.mock('./ProfileFollowersNote', () => ({ ProfileFollowersNote: () => null }));

/** Draws the numbers of a profile with these totals, in English. */
function draw(counts: { chapters: number; reads: number }, isMe = false) {
  const profile = { handle: 'inkwolf', isMe, counts } as unknown as WriterProfile;
  renderWithProviders(
    <MemoryRouter>
      <ProfileStats profile={profile} />
    </MemoryRouter>,
    'en',
  );
}

describe('"In numbers" on a profile', () => {
  beforeEach(() => {
    totals.followers = 0;
    totals.following = 0;
  });

  it('is not there for a reader while every number is zero', () => {
    draw({ chapters: 0, reads: 0 });
    expect(screen.queryByRole('heading', { name: 'In numbers' })).not.toBeInTheDocument();
  });

  it('leaves out only the zeros for a reader', () => {
    totals.followers = 1;
    draw({ chapters: 3, reads: 0 });
    expect(screen.getAllByRole('definition').map((each) => each.textContent)).toEqual(['3', '1']);
  });

  it('shows members their own numbers, zero included', () => {
    draw({ chapters: 0, reads: 0 }, true);
    expect(screen.getAllByRole('definition').map((each) => each.textContent)).toEqual([
      '0',
      '0',
      '0',
      '0',
    ]);
  });
});
