/**
 * Tries the signing of the Android file with an invented key, and protects the rules of the job that
 * makes it (S1-E16-86; the rules are Sam's, 2 Jan 2027).
 * Who calls it: Vitest. What it calls next: sign-android-bundle.sh, with Java's keytool and openssl.
 */
import { execFileSync, spawnSync } from 'node:child_process';
import { existsSync, mkdtempSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

import { afterAll, beforeAll, describe, expect, it } from 'vitest';

const script = fileURLToPath(new URL('sign-android-bundle.sh', import.meta.url));
const workflow = readFileSync(
  fileURLToPath(new URL('../../.github/workflows/android-release.yml', import.meta.url)),
  'utf8',
);
const KEY_PASSWORD = 'an-invented-key-password';
const FILE_PASSWORD = 'an invented password for the file';

describe('signing the Android file with an invented key', () => {
  let folder = '';
  const at = (name: string): string => join(folder, name);

  /** Runs the script in the test's folder. @param settings - what stands in the environment */
  function sign(settings: Record<string, string>) {
    return spawnSync(script, [at('unsigned.aab'), at('locked')], {
      encoding: 'utf8',
      env: { PATH: process.env.PATH, TMPDIR: at('temporary'), ...settings },
    });
  }

  /** The invented key and passwords, as the job would give them. */
  const settings = (): Record<string, string> => ({
    UPLOAD_KEY_FILE_BASE64: readFileSync(at('upload.p12')).toString('base64'),
    UPLOAD_KEY_PASSWORD: KEY_PASSWORD,
    FILE_PASSWORD,
  });

  beforeAll(() => {
    folder = mkdtempSync(join(tmpdir(), 'signing-test-'));
    execFileSync('mkdir', [at('temporary')]);
    execFileSync(
      'keytool',
      [
        ...[
          '-genkeypair',
          '-keystore',
          at('upload.p12'),
          '-storetype',
          'PKCS12',
          '-alias',
          'upload',
        ],
        ...['-keyalg', 'RSA', '-keysize', '2048', '-validity', '2', '-dname', 'CN=Invented'],
        ...['-storepass', KEY_PASSWORD],
      ],
      { stdio: 'ignore' },
    );
    // An .aab is a zip file like a .jar, so a small .jar stands in for it.
    writeFileSync(at('inside.txt'), 'the app');
    execFileSync('jar', ['--create', '--file', at('unsigned.aab'), '-C', folder, 'inside.txt'], {
      stdio: 'ignore',
    });
  }, 60_000);

  afterAll(() => {
    rmSync(folder, { recursive: true, force: true });
  });

  it('signs the file, locks it, and the password opens it again', () => {
    const run = sign(settings());
    expect(run.stderr.replace(/^Picked up JAVA_TOOL_OPTIONS.*\n/gm, '')).toBe('');
    expect(run.status).toBe(0);

    // The same command stands in docs/runbooks/android-release.md.
    execFileSync(
      'openssl',
      [
        ...['enc', '-d', '-aes-256-cbc', '-md', 'sha256', '-pbkdf2', '-iter', '600000'],
        ...['-pass', 'env:FILE_PASSWORD', '-in', at('locked'), '-out', at('signed.aab')],
      ],
      { env: { PATH: process.env.PATH, FILE_PASSWORD } },
    );
    const check = execFileSync('jarsigner', ['-verify', at('signed.aab')], { encoding: 'utf8' });
    expect(check).toContain('jar verified.');
    const checksum = execFileSync('sha256sum', [at('signed.aab')], { encoding: 'utf8' });
    expect(run.stdout).toContain(checksum.split(' ')[0]);
    expect(run.stdout).toMatch(/Fingerprint of the upload key, SHA256: [0-9A-F:]{95}/);
  }, 60_000);

  it('prints no password and leaves no key behind, also when the key does not open', () => {
    const wrong = sign({ ...settings(), UPLOAD_KEY_PASSWORD: 'not-the-password' });
    expect(wrong.status).not.toBe(0);
    // The log says why, or nobody could repair it.
    expect(wrong.stderr).toContain('password was incorrect');
    const right = sign(settings());
    for (const run of [wrong, right]) {
      const words = run.stdout + run.stderr;
      for (const secret of [KEY_PASSWORD, FILE_PASSWORD, 'not-the-password']) {
        expect(words).not.toContain(secret);
      }
    }
    expect(readdirSync(at('temporary'))).toEqual([]);
  }, 60_000);

  it('stops before it writes anything when a setting is missing or the password of the file is short', () => {
    rmSync(at('locked'), { force: true });
    expect(sign({ ...settings(), FILE_PASSWORD: '' }).stderr).toContain('FILE_PASSWORD is missing');
    expect(sign({ ...settings(), FILE_PASSWORD: 'short' }).stderr).toContain('at least 20');
    expect(existsSync(at('locked'))).toBe(false);
  });
});

describe('the job that makes the Android file for Google Play', () => {
  const signJob = workflow.slice(workflow.indexOf('\n  sign:'));

  it('starts only by hand and only on main', () => {
    const triggers = workflow.slice(workflow.indexOf('\non:'), workflow.indexOf('\nconcurrency:'));
    expect(triggers).toContain('workflow_dispatch:');
    expect(triggers).not.toMatch(
      /\b(push|pull_request|pull_request_target|schedule|workflow_run|workflow_call):/,
    );
    expect(workflow.match(/if: \$\{\{ github\.ref == 'refs\/heads\/main' \}\}/g)).toHaveLength(2);
  });

  it('gives the key only to the second job, which waits for Robert', () => {
    expect(signJob).toContain('environment: google-play');
    const buildJob = workflow.slice(0, workflow.indexOf('\n  sign:'));
    expect(buildJob).not.toContain('{{ secrets.');
    expect(buildJob).not.toContain('environment:');
    expect(signJob.match(/\{\{ secrets\./g)).toHaveLength(3);
    expect(signJob).not.toMatch(/gradlew|npm /);
  });

  it('checks the database key before it builds', () => {
    expect(workflow).toContain('check-database-settings.sh');
    expect(workflow.indexOf('check-database-settings.sh')).toBeLessThan(
      workflow.indexOf('gradlew'),
    );
  });

  it('uses no cache, and only actions fixed to a full commit hash', () => {
    const actions = [...workflow.matchAll(/uses: (\S+)/g)].map((match) => match[1]);
    expect(actions.length).toBeGreaterThan(0);
    for (const action of actions) expect(action).toMatch(/@[0-9a-f]{40}$/);
    expect(workflow).not.toMatch(/actions\/cache|setup-gradle|cache:/);
  });

  it('keeps only the unsigned and the locked file, for one day', () => {
    const kept = [...workflow.matchAll(/^ {10}path: (\S+)$/gm)].map((match) => match[1]);
    expect(kept).toEqual([
      'apps/kotlin/androidApp/build/outputs/bundle/release/androidApp-release.aab',
      'ghemotoc-android.aab.locked',
    ]);
    expect(workflow.match(/retention-days: 1\n/g)).toHaveLength(2);
  });
});
