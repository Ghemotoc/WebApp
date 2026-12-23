/**
 * Tests for deciding a teacher check (S1-E2-11, S1-E2-25): the proof is logged once more right
 * before it is deleted, because Storage deletes only a file the staff member may read at that
 * moment, and a refusal stops the decision. The database rules are pgTAP 204 and 598.
 */
import { describe, expect, it, vi } from 'vitest';

import type { AppSupabaseClient } from '@/lib/supabase';

import { decideTeacherCheck, TeacherCheckError, type TeacherDecisionChange } from './teacherChecks';

/** An approval of a request whose proof waits in Storage. */
const approval: TeacherDecisionChange = {
  checkId: 'check-1',
  decision: 'approved',
  reason: 'Staff card checked.',
  proofPath: 'proof.pdf',
};

/**
 * A client that writes down each call in order.
 *
 * @param openError - the error admin_open_teacher_proof() answers with, or null
 */
function recordingClient(openError: { code: string } | null) {
  const calls: string[] = [];
  const client = {
    rpc: vi.fn(async (name: string) => {
      calls.push(name);
      if (name !== 'admin_open_teacher_proof') return { data: null, error: null };
      return { data: openError === null ? 'proof.pdf' : null, error: openError };
    }),
    storage: {
      from: (bucket: string) => ({
        remove: async (names: string[]) => {
          calls.push(`remove ${bucket}/${names.join(',')}`);
          return { data: [], error: null };
        },
      }),
    },
  } as unknown as AppSupabaseClient;
  return { client, calls };
}

describe('decideTeacherCheck', () => {
  it('logs the proof, deletes it and then saves the decision', async () => {
    const { client, calls } = recordingClient(null);
    await decideTeacherCheck(client, approval);
    expect(calls).toEqual([
      'admin_open_teacher_proof',
      'remove teacher-proofs/proof.pdf',
      'admin_decide_teacher_check',
    ]);
  });

  it('saves the decision straight away when there is no proof', async () => {
    const { client, calls } = recordingClient(null);
    await decideTeacherCheck(client, { ...approval, proofPath: null });
    expect(calls).toEqual(['admin_decide_teacher_check']);
  });

  it('stops before deleting anything when the proof can’t be logged', async () => {
    const { client, calls } = recordingClient({ code: '42501' });
    await expect(decideTeacherCheck(client, approval)).rejects.toBeInstanceOf(TeacherCheckError);
    expect(calls).toEqual(['admin_open_teacher_proof']);
  });
});
