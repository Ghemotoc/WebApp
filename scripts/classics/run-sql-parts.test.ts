/**
 * run-sql-parts: after a part whose rows keep no revision ("no_revision": true; Quinn, 1 Jan 2027) the
 * runner vacuums public.chapters as its own command (never "vacuum full") and logs the part's seconds,
 * the vacuum's seconds and the size before and after; other parts get no vacuum. psql and curl are
 * stand-ins here that only write down what they were asked; no database or site is reached.
 * Who runs it: Vitest (npm test, the "scripts" project). It needs bash 4 or later (mapfile), as on the
 * workflow's Ubuntu runner, and is skipped on an older bash.
 */
import { spawnSync } from 'node:child_process';
import { chmodSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

import { afterAll, describe, expect, it } from 'vitest';

const runner = join(process.cwd(), 'scripts/classics/run-sql-parts.sh');
const work = mkdtempSync(join(tmpdir(), 'run-sql-parts-'));
afterAll(() => rmSync(work, { recursive: true, force: true }));
const bashMajor = Number(spawnSync('bash', ['-c', 'echo ${BASH_VERSINFO[0]}'], { encoding: 'utf8' }).stdout.trim());

const bin = join(work, 'bin');
const log = join(work, 'psql.log');
mkdirSync(bin);
writeFileSync(join(bin, 'psql'), `#!/usr/bin/env bash
printf '%s\\n' "$*" >> "${log}"
case "$*" in *pg_database_size*) echo 1000 ;; esac
exit 0
`);
writeFileSync(join(bin, 'curl'), `#!/usr/bin/env bash
out=/dev/null; fmt=''
while [ $# -gt 0 ]; do
  case "$1" in --output) out="$2"; shift ;; --write-out) fmt="$2"; shift ;; --dump-header) : > "$2"; shift ;; esac
  shift
done
case "$fmt" in *content_type*) echo 'User-agent: *' > "$out"; printf 'text/plain' ;; *) : > "$out"; printf '200' ;; esac
`);
chmodSync(join(bin, 'psql'), 0o755);
chmodSync(join(bin, 'curl'), 0o755);

function run(parts: string[]): { status: number | null; stdout: string; psql: string } {
  const folder = mkdtempSync(join(work, 'parts-'));
  parts.forEach((text, index) => writeFileSync(join(folder, `part-00${index + 1}.sql`), text));
  rmSync(log, { force: true });
  const result = spawnSync('bash', [runner, folder], {
    encoding: 'utf8',
    env: { ...process.env, PATH: `${bin}:${process.env.PATH}`, DATABASE_URL: 'postgres://test', SITE_URL: 'https://example.org', PAUSE_SECONDS: '0' },
  });
  let psql = '';
  try { psql = readFileSync(log, 'utf8'); } catch { /* no call */ }
  return { status: result.status, stdout: result.stdout, psql };
}

describe.skipIf(bashMajor < 4)('run-sql-parts', () => {
  it('vacuums the chapters after a part without revision, and only then', () => {
    const plain = 'select pg_temp.load_classic($w1${"title":"A","patch":[]}$w1$);\n';
    const noRevision = 'select pg_temp.load_classic($w2${"title":"B","no_revision":true,"patch":[]}$w2$);\n';
    const result = run([plain, noRevision]);
    expect(result.status).toBe(0);
    expect(result.psql.match(/vacuum public\.chapters/g)).toHaveLength(1);
    expect(result.psql).not.toMatch(/vacuum full/i);
    expect(result.stdout).toMatch(/Part 2: database size before: 1000/);
    expect(result.stdout).toMatch(/Part 2: took \d+ seconds \(no revision kept\)/);
    expect(result.stdout).toMatch(/Part 2: vacuum of public\.chapters took \d+ seconds/);
    expect(result.stdout).toMatch(/Part 2: database size after the vacuum: 1000/);
    expect(result.stdout).not.toMatch(/Part 1: vacuum/);
  });
});
