/**
 * Tests for the member details calls (ADMIN-EDIT, DOB-1): the date of birth goes to its own
 * function, every other detail to admin_set_member_detail(), and refusals become words the panel
 * knows. The database rules are pgTAP 486 (date of birth) and the ADMIN-EDIT tests.
 */
import { describe, expect, it, vi } from 'vitest';

import type { AppSupabaseClient } from '@/lib/supabase';

import { changeMemberDetail, memberDetailFailureOf, MemberDetailError } from './memberDetails';

/** A client whose rpc answers once with this result. */
function clientAnswering(result: { data: unknown; error: unknown }) {
  return { rpc: vi.fn(async () => result) } as unknown as AppSupabaseClient;
}

describe('changeMemberDetail', () => {
  it('sends a date of birth to admin_set_birth_date() with the reason', async () => {
    const client = clientAnswering({ data: '1990-03-14', error: null });
    await changeMemberDetail(client, 'member-1', {
      detail: 'birth_date',
      value: '1990-03-14',
      reason: 'Typo at sign-up, checked with the member',
    });
    expect(client.rpc).toHaveBeenCalledWith('admin_set_birth_date', {
      target_user_id: 'member-1',
      new_birth_date: '1990-03-14',
      reason_given: 'Typo at sign-up, checked with the member',
    });
  });

  it('sends other details to admin_set_member_detail()', async () => {
    const client = clientAnswering({ data: 'Lia', error: null });
    await changeMemberDetail(client, 'member-1', { detail: 'pen_name', value: 'Lia', reason: 'r' });
    expect(client.rpc).toHaveBeenCalledWith('admin_set_member_detail', {
      target_user_id: 'member-1',
      detail_name: 'pen_name',
      new_value: 'Lia',
      reason_given: 'r',
    });
  });

  it('says when another year was typed: only the age check changes the year', async () => {
    const client = clientAnswering({
      data: null,
      error: { code: '23514', hint: 'birth_year_fixed' },
    });
    await expect(
      changeMemberDetail(client, 'member-1', {
        detail: 'birth_date',
        value: '1991-03-14',
        reason: 'r',
      }),
    ).rejects.toEqual(new MemberDetailError('birth_year_fixed'));
    expect(memberDetailFailureOf({ code: '23514', hint: 'not_a_past_day' })).toBe('not_a_past_day');
  });
});
