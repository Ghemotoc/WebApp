/**
 * Tests for the IP address rows on a suspected abuse image's record (story S1-E10-23; Nora, SAFETY,
 * 23 Dec 2026).
 */
import { describe, expect, it } from 'vitest';

import { createI18n } from '@/lib/i18n';
import type { Json } from '@/lib/database.types';

import { evidenceFrom } from '../api/abuseImageEvidence';
import { registerModerationTranslations } from '../registerModerationTranslations';

import { evidenceAddressRows } from './evidenceAddressRows';

/** The rows for a record, as "label: value" lines in English. */
function linesFor(fields: Record<string, Json>): string[] {
  const i18n = createI18n('en');
  registerModerationTranslations(i18n);
  const evidence = evidenceFrom({ id: 'e1', addressesUntil: '2027-12-23T10:00:00Z', ...fields });
  if (evidence === null) throw new Error('no evidence');
  const format = new Intl.DateTimeFormat('en-GB', { dateStyle: 'medium', timeZone: 'UTC' });
  const rows = evidenceAddressRows(evidence, i18n.getFixedT('en', 'moderation'), format);
  return rows.map((row) => `${row.label}: ${row.value}`);
}

describe('the IP address rows of the record', () => {
  it('show only the upload address while nothing was copied', () => {
    expect(linesFor({ addresses: null })).toEqual(['Upload IP address, scrambled: None held']);
  });

  it('show the session address in full and the sign-up one as kept', () => {
    const lines = linesFor({
      addresses: {
        signUpIpScrambled: 'dddd',
        signUpIpPeriod: '2026-12',
        sessionIp: '203.0.113.7',
        sessionIpAt: '2026-12-22T10:00:00Z',
      },
    });
    expect(lines).toContain(
      'Sign-up IP address, scrambled: Kept (scrambled with the key for 2026-12)',
    );
    expect(lines).toContain(
      'Session IP address: 203.0.113.7, last used 22 Dec 2026. It may not be the upload address.',
    );
    expect(lines).toContain('IP addresses kept until: 23 Dec 2027');
    expect(lines.join()).not.toContain('dddd');
  });

  it('say "None held" when the account had neither', () => {
    const lines = linesFor({ addresses: { signUpIpScrambled: null, sessionIp: null } });
    expect(lines).toContain('Sign-up IP address, scrambled: None held');
    expect(lines).toContain('Session IP address: None held');
  });

  it('name the other case that holds an address for the same account', () => {
    const lines = linesFor({ addresses: null, addressesInCase: 'GH-7' });
    const words = 'This record lacks an address. Case GH-7 holds one for this account.';
    expect(lines).toContain(`Sign-up IP address, scrambled: ${words}`);
    expect(lines).toContain(`Session IP address: ${words}`);
  });

  it('name the police request that keeps them longer', () => {
    const lines = linesFor({
      hasScrambledIp: true,
      addressesHeld: true,
      policeRequest: { requestedOn: '2026-12-23', name: 'Police, Cluj', reference: 'K-1' },
    });
    expect(lines).toContain('Police request: Police, Cluj asked on 23 Dec 2026 (K-1)');
    expect(lines).toContain('IP addresses kept until: Until the legal hold is lifted');
  });
});
