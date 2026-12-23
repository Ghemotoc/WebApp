/**
 * Unit tests for the calls about a banned person's deletion: which function each change calls, and how a
 * refusal is named (S1-E13-11).
 */
import { describe, expect, it, vi } from 'vitest';

import type { AppSupabaseClient } from '@/lib/supabase';

import { BannedDeletionError, changeBannedDeletion, fetchBannedDeletion } from './bannedDeletion';

/** A client whose rpc() gives one answer. */
function clientAnswering(answer: { data: unknown; error: unknown }) {
  const rpc = vi.fn(() => Promise.resolve(answer));
  return { client: { rpc } as unknown as AppSupabaseClient, rpc };
}

const requestId = '00000000-0000-4000-9e00-000000000d01';

describe('a banned person’s deletion (S1-E13-11)', () => {
  it('is null when the account isn’t banned', async () => {
    const { client } = clientAnswering({ data: null, error: null });
    expect(await fetchBannedDeletion(client, requestId)).toBeNull();
  });

  it('refuses an answer of another shape', async () => {
    const { client } = clientAnswering({ data: { is_planned: 'yes' }, error: null });
    await expect(fetchBannedDeletion(client, requestId)).rejects.toBeInstanceOf(
      BannedDeletionError,
    );
  });

  it('plans with one function, and stops and hurries with the other', async () => {
    const { client, rpc } = clientAnswering({ data: null, error: null });
    await changeBannedDeletion(client, requestId, 'plan', 'checked');
    await changeBannedDeletion(client, requestId, 'stop', 'took it back');
    expect(rpc.mock.calls).toEqual([
      ['admin_plan_banned_deletion', { target_request_id: requestId, note_text: 'checked' }],
      [
        'admin_change_banned_deletion',
        { target_request_id: requestId, note_text: 'took it back', wanted_change: 'stop' },
      ],
    ]);
  });

  it.each([
    [{ code: '23514', hint: 'copy_not_opened' }, 'copy_not_opened'],
    [{ code: '42501', hint: null }, 'not_allowed'],
    [{ code: '08006', hint: null }, 'unreachable'],
  ])('names a refusal (%o)', async (error, failure) => {
    const { client } = clientAnswering({ data: null, error });
    await expect(changeBannedDeletion(client, requestId, 'hurry', 'note')).rejects.toMatchObject({
      failure,
    });
  });
});
