/**
 * Tests for the reasons decideAppeal() gives when the database refuses (S1-E2-28).
 */
import { describe, expect, it, vi } from 'vitest';

import type { AppSupabaseClient } from '@/lib/supabase';

import { decideAppeal } from './appeals';
import { ModerationError } from './moderationQueue';

/** The failure decideAppeal() throws when the database answers with this error. */
async function failureFor(error: { code: string; hint?: string }): Promise<unknown> {
  const client = {
    rpc: vi.fn(async () => ({ data: null, error })),
  } as unknown as AppSupabaseClient;
  const decision = { outcome: 'upheld' as const, note: 'Checked.', messageToPerson: 'It is open.' };
  return decideAppeal(client, 'appeal-1', decision).catch((thrown: unknown) =>
    thrown instanceof ModerationError ? thrown.failure : thrown,
  );
}

describe('decideAppeal', () => {
  it('says the date of birth comes first when the account still says under 18', async () => {
    expect(await failureFor({ code: '23514', hint: 'still_under_18' })).toBe('still_under_18');
  });

  it('keeps the general reasons for the other refusals', async () => {
    expect(await failureFor({ code: '23514' })).toBe('refused');
    expect(await failureFor({ code: '42501' })).toBe('not_allowed');
  });
});
