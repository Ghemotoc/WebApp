/**
 * open-everywhere: guards against an empty country list that nobody meant (Quinn, 1 Jan 2027).
 *
 * What it checks: build-load-sql.py writes hidden_in_countries as the row has it, so an empty list opens a
 * book in every country. The build stops on an empty list unless the row says "open_everywhere": true, and
 * on that mark next to a list that is not empty. A row without the field, or with a real list, builds.
 * The packs used here are made up for the test and hold no text of a real book.
 * Who runs it: Vitest (npm test, the "scripts" project); it calls python3.
 */
import { spawnSync } from 'node:child_process';
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { gzipSync } from 'node:zlib';

import { afterAll, describe, expect, it } from 'vitest';

const script = join(process.cwd(), 'scripts/classics/build-load-sql.py');
const work = mkdtempSync(join(tmpdir(), 'open-everywhere-'));

/** Builds one made-up pack and returns the script's exit code and error text. */
function build(name: string, rows: object[]): { status: number | null; stderr: string } {
  const pack = join(work, `works-${name}.jsonl.gz`);
  writeFileSync(pack, gzipSync(rows.map((row) => JSON.stringify(row)).join('\n') + '\n'));
  const run = spawnSync('python3', [script, join(work, `out-${name}`), pack], { encoding: 'utf8' });
  return { status: run.status, stderr: run.stderr };
}

const flagsRow = {
  id: 'en-test-open-everywhere',
  title: 'Test',
  author: 'Test',
  language: 'en',
  source_url: 'https://example.org/test-open-everywhere',
  details_only: true,
  flags_only: true,
  chapters: [],
};

afterAll(() => rmSync(work, { recursive: true, force: true }));

describe('an empty hidden_in_countries list', () => {
  it('stops the build when the row does not say it opens the book everywhere', () => {
    const run = build('empty', [{ ...flagsRow, hidden_in_countries: [] }]);
    expect(run.status).not.toBe(0);
    expect(run.stderr).toContain('opens the book in every country');
  });

  it('builds when the row says "open_everywhere": true', () => {
    expect(build('open', [{ ...flagsRow, hidden_in_countries: [], open_everywhere: true }]).status).toBe(0);
  });

  it('stops "open_everywhere" next to a list that is not empty, or without a list, or not true', () => {
    expect(build('open-list', [{ ...flagsRow, hidden_in_countries: ['SE'], open_everywhere: true }]).status).not.toBe(0);
    expect(build('open-nolist', [{ ...flagsRow, open_everywhere: true }]).status).not.toBe(0);
    expect(build('open-false', [{ ...flagsRow, hidden_in_countries: [], open_everywhere: false }]).status).not.toBe(0);
  });

  it('builds a row with a real list, and a row without the field', () => {
    expect(build('list', [{ ...flagsRow, hidden_in_countries: ['SE', 'NO'] }]).status).toBe(0);
    expect(build('nofield', [flagsRow]).status).toBe(0);
  });
});
