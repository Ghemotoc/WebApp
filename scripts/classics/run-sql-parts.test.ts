/**
 * run-sql-parts: after a part whose rows keep no revision ("no_revision": true; Quinn, 1 Jan 2027) the
 * runner vacuums public.chapters in its own psql session with a 15-minute limit, vacuum_cost_delay 2ms and
 * truncate false (never "vacuum full")
 * and logs the part's seconds, the vacuum's seconds and the size before and after; other parts get no
 * vacuum. A failed vacuum, or one answered with "skipping", stops the run. The parts come from the real
 * build-load-sql.py; psql and curl are stand-ins that only write down what they were asked, so no
 * database or site is reached. The rows are made up for the test.
 * Who runs it: Vitest (npm test, the "scripts" project). It needs bash 4 or later (mapfile), as on the
 * workflow's Ubuntu runner, and is skipped on an older bash.
 */
import { spawnSync } from 'node:child_process';
import { chmodSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { gzipSync } from 'node:zlib';

import { afterAll, describe, expect, it } from 'vitest';

const runner = join(process.cwd(), 'scripts/classics/run-sql-parts.sh');
const builder = join(process.cwd(), 'scripts/classics/build-load-sql.py');
const work = mkdtempSync(join(tmpdir(), 'run-sql-parts-'));
afterAll(() => rmSync(work, { recursive: true, force: true }));
const bashMajor = Number(spawnSync('bash', ['-c', 'echo ${BASH_VERSINFO[0]}'], { encoding: 'utf8' }).stdout.trim());

const bin = join(work, 'bin');
const log = join(work, 'psql.log');
mkdirSync(bin);
writeFileSync(join(bin, 'psql'), `#!/usr/bin/env bash
printf '%s\\n' "$*" >> "${log}"
case "$*" in
  *pg_database_size*) echo 1000 ;;
  *--file*) if [ -n "\${FAKE_ANSWER:-}" ]; then printf '%s\\n' "\${FAKE_ANSWER}"; fi ;;
  *vacuum*) if [ -n "\${FAKE_VACUUM_SKIPS:-}" ]; then echo 'WARNING:  skipping "chapters" --- only table or database owner can vacuum it' >&2; fi ;;
esac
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

const a = '0123456789abcdef0123456789abcdef';
const b = 'fedcba9876543210fedcba9876543210';
const finding = { title: 'Test', author: 'Test', language: 'en', source_url: 'https://example.org/test', chapters: [] };
const plainRow = { ...finding, id: 'test-plain', patch: [{ position: 1, before_md5: a, after_md5: b, changes: [[10, 'l', 'f']] }] };
const noRevisionRow = { ...finding, id: 'test-norev', title: 'Test two', no_revision: true, patch: [{ position: 1, before_md5: a, after_md5: b, changes: [[0, '\\1', '1\\']] }] };

/** The real builder's parts for one made-up pack. */
function parts(name: string, rows: object[]): string {
  const pack = join(work, `works-${name}.jsonl.gz`);
  writeFileSync(pack, gzipSync(rows.map((row) => JSON.stringify(row)).join('\n') + '\n'));
  const out = join(work, `sql-${name}`);
  expect(spawnSync('python3', [builder, out, pack], { encoding: 'utf8' }).status).toBe(0);
  return out;
}

function run(folder: string, extra: Record<string, string> = {}): { status: number | null; stdout: string; stderr: string; psql: string } {
  rmSync(log, { force: true });
  const result = spawnSync('bash', [runner, folder], {
    encoding: 'utf8',
    env: { ...process.env, PATH: `${bin}:${process.env.PATH}`, DATABASE_URL: 'postgres://test', SITE_URL: 'https://example.org', PAUSE_SECONDS: '0', ...extra },
  });
  let psql = '';
  try { psql = readFileSync(log, 'utf8'); } catch { /* no call */ }
  return { status: result.status, stdout: result.stdout, stderr: result.stderr, psql };
}

describe.skipIf(bashMajor < 4)('run-sql-parts', () => {
  it('vacuums the chapters after a part the builder wrote without revision, with its own limit', () => {
    const folder = parts('norev', [noRevisionRow]);
    expect(readdirSync(folder).some((file) => /"no_revision": *true/.test(readFileSync(join(folder, file), 'utf8')))).toBe(true);
    const result = run(folder);
    expect(result.status).toBe(0);
    expect(result.psql.match(/vacuum \(truncate false\) public\.chapters/g)).toHaveLength(1);
    expect(result.psql).toMatch(/set statement_timeout = '15min' -c set vacuum_cost_delay = '2ms' -c vacuum \(truncate false\) public\.chapters -c reset vacuum_cost_delay -c reset statement_timeout/);
    expect(result.psql).not.toMatch(/vacuum full/i);
    expect(result.stdout).toMatch(/Part 1: database size before: 1000/);
    expect(result.stdout).toMatch(/Part 1: took \d+ seconds \(no revision kept\)/);
    expect(result.stdout).toMatch(/Part 1: vacuum of public\.chapters took \d+ seconds/);
    expect(result.stdout).toMatch(/Part 1: database size after the vacuum: 1000/);
  });
  it('vacuums after a part that joins line ends without revision', () => {
    const lineRow = { ...finding, id: 'test-lines', title: 'Test three', no_revision: 'line_ends', patch: [{ position: 1, before_md5: a, after_md5: b, changes: [[10, '  \n', ' ']] }] };
    const result = run(parts('lines', [lineRow]));
    expect(result.status).toBe(0);
    expect(result.psql.match(/vacuum \(truncate false\) public\.chapters/g)).toHaveLength(1);
  });
  it('lists a book the move guard skipped, or a chapter left out, as not found or unchanged', () => {
    const guarded = run(parts('guarded', [plainRow]), { FAKE_ANSWER: 'Test: skipped by the move guard' });
    expect(guarded.status).toBe(0);
    expect(guarded.stdout).toMatch(/0 saved, 0 already right, 1 not found or unchanged/);
    expect(guarded.stdout).toMatch(/not found or unchanged: Test \(en\): skipped by the move guard/);
    const partly = run(parts('partly', [plainRow]), { FAKE_ANSWER: 'Test: patch already right; chapter 2 skipped' });
    expect(partly.stdout).toMatch(/not found or unchanged: Test \(en\): patch already right; chapter 2 skipped/);
  });
  it('gives a part with revisions no vacuum', () => {
    const result = run(parts('plain', [plainRow]));
    expect(result.status).toBe(0);
    expect(result.psql).not.toMatch(/vacuum/);
  });
  it('stops after end_part and says where to carry on', () => {
    // Three small parts written by hand, so the count does not hang on the builder's part size.
    const folder = join(work, 'sql-ends');
    mkdirSync(folder);
    for (const n of ['001', '002', '003']) writeFileSync(join(folder, `part-${n}.sql`), 'begin;\ncommit;\n');
    const result = run(folder, { END_PART: '1' });
    expect(result.status).toBe(0);
    expect(result.stdout).toMatch(/Part 1 of /);
    expect(result.stdout).not.toMatch(/Part 2 of /);
    expect(result.stdout).toMatch(/parts 1 to 1 of 3 are in; carry on with start_part 2/);
  });
  it('refuses an end_part before start_part or past the last part', () => {
    const folder = parts('endbad', [plainRow]);
    expect(run(folder, { START_PART: '1', END_PART: '5' }).status).toBe(64);
    expect(run(folder, { END_PART: 'x' }).status).toBe(64);
  });
  it('runs to the last part when end_part is 0', () => {
    const result = run(parts('endzero', [plainRow]), { END_PART: '0' });
    expect(result.status).toBe(0);
    expect(result.stdout).toMatch(/Finished: parts 1 to 1 are in\./);
  });
  it('stops when the vacuum is skipped', () => {
    const result = run(parts('skip', [noRevisionRow]), { FAKE_VACUUM_SKIPS: '1' });
    expect(result.status).toBe(70);
    expect(result.stderr).toMatch(/vacuum of public\.chapters did not run/);
  });
});
