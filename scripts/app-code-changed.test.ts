/**
 * Tests scripts/ci/app-code-changed.sh, which decides whether a pull request needs the iPhone job
 * (S1-E1-08, CI-5). Each test makes a small throwaway git repository with a merge commit, as
 * GitHub does for a pull request, and runs the real script in it.
 */
import { execFileSync } from 'node:child_process';
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

import { afterEach, beforeEach, describe, expect, it } from 'vitest';

const scriptPath = fileURLToPath(new URL('./ci/app-code-changed.sh', import.meta.url));

/** The throwaway repository of the running test. */
let repository = '';

/** Runs git in the throwaway repository, with a made-up author and none of this machine's settings. */
function git(...parameters: string[]): void {
  const author = ['-c', 'user.name=Test', '-c', 'user.email=test@example.com'];
  execFileSync('git', [...author, '-c', 'commit.gpgsign=false', ...parameters], {
    cwd: repository,
    env: { ...process.env, GIT_CONFIG_GLOBAL: '/dev/null', GIT_CONFIG_SYSTEM: '/dev/null' },
    stdio: 'pipe',
  });
}

/** Writes a file in the throwaway repository and commits it. */
function commitFile(path: string, text: string): void {
  const fullPath = join(repository, path);
  mkdirSync(dirname(fullPath), { recursive: true });
  writeFileSync(fullPath, text);
  git('add', '-A');
  git('commit', '-m', `Change ${path}`);
}

/**
 * Makes a pull request with one change, merges it as GitHub does, and asks the script.
 *
 * @param change - commits the change on the pull request's branch
 * @returns what the script prints: "true" or "false"
 */
function answerFor(change: () => void): string {
  git('checkout', '-b', 'pull-request');
  change();
  // Main moves on meanwhile, in app code: that is main's change, not the pull request's.
  git('checkout', 'main');
  commitFile('apps/kotlin/other.kt', 'changed on main');
  git('merge', '--no-ff', '--no-edit', 'pull-request');
  return execFileSync('bash', [scriptPath], { cwd: repository, encoding: 'utf8' }).trim();
}

describe('app-code-changed.sh', () => {
  beforeEach(() => {
    repository = mkdtempSync(join(tmpdir(), 'app-code-changed-'));
    git('init', '-b', 'main');
    commitFile('apps/kotlin/app.kt', 'an app file with enough words for git to see it move');
    // A second one stays behind, so moving the first is not read as renaming the whole folder.
    commitFile('apps/kotlin/stays.kt', 'another app file that never moves');
  });

  afterEach(() => rmSync(repository, { recursive: true, force: true }));

  it('says false when only the website changes, even if main changed app code meanwhile', () => {
    expect(answerFor(() => commitFile('src/main.tsx', 'website'))).toBe('false');
  });

  it.each([
    'apps/kotlin/app.kt',
    'contracts/app-database-allowlist.json',
    '.github/workflows/apps.yml',
  ])('says true when %s changes', (path) => {
    expect(answerFor(() => commitFile(path, 'changed'))).toBe('true');
  });

  it('says true when an app file moves out of the app folder', () => {
    const moveFile = () => {
      git('mv', 'apps/kotlin/app.kt', 'moved.kt');
      git('commit', '-m', 'Move a file');
    };
    expect(answerFor(moveFile)).toBe('true');
  });

  it('is not fooled by a folder whose name only ends the same', () => {
    expect(answerFor(() => commitFile('docs/apps/notes.md', 'notes'))).toBe('false');
  });
});
