/**
 * Tests for the member details calls (ADMIN-EDIT, DOB-1): the date of birth goes to its own
 * function, every other detail to admin_set_member_detail(), and refusals become words the panel
 * knows. The database rules are pgTAP 486 (date of birth) and the ADMIN-EDIT tests.
 */
import { describe, expect, it, vi } from 'vitest';

import type { AppSupabaseClient } from '@/lib/supabase';

import {
  askBirthDateProof,
  changeMemberDetail,
  memberDetailFailureOf,
  MemberDetailError,
} from './memberDetails';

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

  it('says when a date that makes the member older needs a document first', async () => {
    const client = clientAnswering({
      data: null,
      error: { code: '23514', hint: 'proof_needed' },
    });
    await expect(
      changeMemberDetail(client, 'member-1', {
        detail: 'birth_date',
        value: '1991-03-14',
        reason: 'r',
      }),
    ).rejects.toEqual(new MemberDetailError('proof_needed'));
    expect(memberDetailFailureOf({ code: '23514', hint: 'not_a_past_day' })).toBe('not_a_past_day');
  });

  it('asks for a document with a reason, and says when it was already asked', async () => {
    const client = clientAnswering({ data: true, error: null });
    await askBirthDateProof(client, 'member-1', 'Says 20, the account says 15');
    expect(client.rpc).toHaveBeenCalledWith('admin_ask_birth_date_proof', {
      target_user_id: 'member-1',
      reason_given: 'Says 20, the account says 15',
    });
    const refusing = clientAnswering({
      data: null,
      error: { code: '23514', hint: 'already_asked' },
    });
    await expect(askBirthDateProof(refusing, 'member-1', 'r')).rejects.toEqual(
      new MemberDetailError('already_asked'),
    );
  });
});
