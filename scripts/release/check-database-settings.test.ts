// Tests of check-database-settings.sh, which keeps a secret key out of the Android file (S1-E16-86).
// Who runs it: Vitest (npm test). Every key here is invented.
// @vitest-environment node
import { spawnSync } from 'node:child_process';
import { describe, expect, it } from 'vitest';

/** Runs the check with an address and [key]. */
function check(key: string, url = 'https://example.supabase.co') {
  return spawnSync('bash', ['scripts/release/check-database-settings.sh'], {
    encoding: 'utf8',
    env: { PATH: process.env.PATH, DATABASE_URL: url, DATABASE_PUBLIC_KEY: key },
  });
}

/** An older key, a JWT, whose middle part holds [role]. */
function olderKey(role: string, extra = ''): string {
  const middle = Buffer.from(JSON.stringify({ iss: 'supabase', role, extra })).toString(
    'base64url',
  );
  return `header.${middle}.signature`;
}

describe('the check of the database settings before the Android file is built', () => {
  it('lets a public key through, a newer and an older one', () => {
    expect(check('sb_publishable_invented').status).toBe(0);
    expect(check(olderKey('anon')).status).toBe(0);
  });

  it('stops at a secret key, a newer and an older one, and never prints it', () => {
    // Different lengths, because base64url leaves out the "=" at the end.
    const secretKeys = ['sb_secret_invented', ' sb_secret_invented'];
    for (const extra of ['', 'a', 'ab', 'ÿþ?>']) secretKeys.push(olderKey('service_role', extra));
    for (const key of secretKeys) {
      const run = check(key);
      expect(run.status).toBe(1);
      expect(run.stderr).toContain('holds a secret key');
      expect(run.stdout + run.stderr).not.toContain(key.trim());
    }
  });

  it('stops when one of the two is missing', () => {
    expect(check('').stderr).toContain('Set the variables');
    expect(check('sb_publishable_invented', '').status).toBe(1);
  });
});
