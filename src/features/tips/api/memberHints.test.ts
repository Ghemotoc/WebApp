/**
 * Tests for reading the tips for new members (board A16, S1-E1-29). Who runs it: `npm test`.
 * Supabase is a small fake here.
 */
import { describe, expect, it, vi } from 'vitest';

import type { AppSupabaseClient } from '@/lib/supabase';

import { fetchMemberHints } from './memberHints';

const tip = { key: 'read_genres', times_shown: 2, last_shown_on: '2027-01-01', is_closed: false };
const answer = {
  is_shown: true,
  is_staff: false,
  joined_on: '2026-12-30',
  today: '2027-01-01',
  hints: [tip, { key: 'home_tips', times_shown: 0, last_shown_on: null, is_closed: true }],
};

/** Reads the tips from a database that answers with the given data. */
function hintsFrom(data: unknown) {
  const rpc = vi.fn().mockResolvedValue({ data, error: null });
  return fetchMemberHints({ rpc } as unknown as AppSupabaseClient);
}

describe('fetchMemberHints', () => {
  it('reads the switch, the days and each tip’s state', async () => {
    await expect(hintsFrom(answer)).resolves.toEqual({
      isShown: true,
      isStaff: false,
      joinedOn: '2026-12-30',
      today: '2027-01-01',
      hints: {
        read_genres: { timesShown: 2, lastShownOn: '2027-01-01', isClosed: false },
        home_tips: { timesShown: 0, lastShownOn: null, isClosed: true },
      },
    });
  });

  it('reads a member without tips yet and without a known first day', async () => {
    const read = await hintsFrom({ ...answer, joined_on: null, hints: [] });
    expect(read.joinedOn).toBeNull();
    expect(read.hints).toEqual({});
  });

  it.each([
    [null],
    [{ ...answer, is_shown: 'yes' }],
    [{ ...answer, today: null }],
    [{ ...answer, hints: null }],
    [{ ...answer, hints: [{ ...tip, key: 'other' }] }],
    [{ ...answer, hints: [{ ...tip, times_shown: 4 }] }],
    [{ ...answer, hints: [{ ...tip, last_shown_on: 5 }] }],
    [{ ...answer, hints: [{ ...tip, is_closed: null }] }],
  ])('refuses an answer of an unknown shape: %j', async (wrong) => {
    await expect(hintsFrom(wrong)).rejects.toThrow('unexpected shape');
  });
});
