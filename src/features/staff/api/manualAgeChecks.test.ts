/**
 * Tests for deciding a manual age check with a corrected date of birth (S1-E2-28). The database's
 * rules are pgTAP 607.
 */
import { beforeEach, describe, expect, it, vi } from 'vitest';

import type { AppSupabaseClient } from '@/lib/supabase';

import { deleteManualCheckProof } from './ageProofs';
import { decideManualAgeCheck, ManualAgeCheckError } from './manualAgeChecks';

vi.mock('./ageProofs', () => ({ deleteManualCheckProof: vi.fn(async () => undefined) }));

/** A decision with a date read from the document. */
const change = {
  requestId: 'request-1',
  decision: 'passed_18' as const,
  reason: 'Read on the passport.',
  correctedBirthDate: '2001-05-14',
};

/** A client whose calls answer with these errors, in order; null means it worked. */
function clientRefusing(...errors: unknown[]) {
  const rpc = vi.fn(async () => ({ data: true, error: errors.shift() ?? null }));
  return { rpc } as unknown as AppSupabaseClient;
}

describe('decideManualAgeCheck', () => {
  beforeEach(() => vi.mocked(deleteManualCheckProof).mockClear());

  it('checks the date first, then deletes the document, then saves the decision', async () => {
    const client = clientRefusing();
    await decideManualAgeCheck(client, change);
    const sent = {
      request_id: 'request-1',
      decision: 'passed_18',
      reason: 'Read on the passport.',
      corrected_birth_date: '2001-05-14',
    };
    expect(client.rpc).toHaveBeenNthCalledWith(1, 'admin_check_birth_date_of_proof', sent);
    expect(deleteManualCheckProof).toHaveBeenCalledTimes(1);
    expect(client.rpc).toHaveBeenNthCalledWith(2, 'admin_decide_manual_age_check', sent);
  });

  it('keeps the document when the date does not fit', async () => {
    const client = clientRefusing({ code: '23514', hint: 'date_does_not_fit' });
    await expect(decideManualAgeCheck(client, change)).rejects.toEqual(
      new ManualAgeCheckError('date_does_not_fit'),
    );
    expect(deleteManualCheckProof).not.toHaveBeenCalled();
  });
});
