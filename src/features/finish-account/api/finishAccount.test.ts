/** Tests for the Finish account reads and writes (DOB-1b); the database side is pgTAP 486. */
import { describe, expect, it, vi } from 'vitest';

import type { AppSupabaseClient } from '@/lib/supabase';

import { BirthDateSaveError, readFinishAccount, saveMyBirthDate } from './finishAccount';
import { safeNextPath } from '../lib/finishAccountVisit';

/** A client whose rpc answers once with this result. */
function clientAnswering(result: { data: unknown; error: unknown }) {
  return { rpc: vi.fn(async () => result) } as unknown as AppSupabaseClient;
}

describe('readFinishAccount', () => {
  it('reads what is owed, and null when signed out', () => {
    expect(
      readFinishAccount({
        needs_birth_date: true,
        needs_email: false,
        email: 'lia@example.com',
        email_sent_at: null,
      }),
    ).toEqual({
      needsBirthDate: true,
      needsEmail: false,
      email: 'lia@example.com',
      emailSentAt: null,
    });
    expect(readFinishAccount(null)).toBeNull();
  });
});

describe('saveMyBirthDate', () => {
  it('sends the day as YYYY-MM-DD and answers the account state', async () => {
    const client = clientAnswering({ data: 'active', error: null });
    await expect(saveMyBirthDate(client, '1990-03-14')).resolves.toBe('active');
    expect(client.rpc).toHaveBeenCalledWith('set_my_birth_date', { new_birth_date: '1990-03-14' });
  });

  it('names the rule that refused it, and "other" for anything else', async () => {
    const refused = clientAnswering({ data: null, error: { hint: 'birth_year_fixed' } });
    await expect(saveMyBirthDate(refused, '1991-03-14')).rejects.toEqual(
      new BirthDateSaveError('birth_year_fixed'),
    );
    const broken = clientAnswering({ data: null, error: { hint: null, message: 'offline' } });
    await expect(saveMyBirthDate(broken, '1990-03-14')).rejects.toHaveProperty('problem', 'other');
  });
});

describe('safeNextPath', () => {
  it('keeps a path on this site and refuses anything else', () => {
    expect(safeNextPath('/library?tab=lists')).toBe('/library?tab=lists');
    expect(safeNextPath('//evil.example')).toBe('/');
    expect(safeNextPath('https://evil.example')).toBe('/');
    expect(safeNextPath(null)).toBe('/');
  });
});
