/**
 * keep-hidden: guards the works that stay hidden in every country (scripts/classics/keep-hidden-ids.txt).
 *
 * What it checks: build-load-sql.py accepts for a listed work only a flags_only row that hides it in
 * every country or a withdraw row (the finding fields, the withdraw text, no chapters), and stops on any other line that names it: a full row, a details or rating row, a title
 * or chapter-title order by its page address, or the same book under another id (found by its source
 * address). The packs used here are made up for the test and hold no text of a real book.
 * Who runs it: Vitest (npm test, the "scripts" project); it calls python3.
 */
import { spawnSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { gzipSync } from 'node:zlib';

import { afterAll, describe, expect, it } from 'vitest';

const script = join(process.cwd(), 'scripts/classics/build-load-sql.py');
const listed = readFileSync(join(process.cwd(), 'scripts/classics/keep-hidden-ids.txt'), 'utf8')
  .split('\n')
  .filter((line) => line.trim() && !line.startsWith('#'))
  .map((line) => line.split(/\s+/));
const [firstId, firstSource, firstCode] = listed[0];
const work = mkdtempSync(join(tmpdir(), 'keep-hidden-'));
const everyCountry = Array.from({ length: 250 }, (_, index) =>
  String.fromCharCode(65 + Math.floor(index / 26), 65 + (index % 26)),
);

/** Builds one made-up pack and returns the script's exit code and error text. */
function build(name: string, rows: object[]): { status: number | null; stderr: string } {
  const pack = join(work, `works-${name}.jsonl.gz`);
  writeFileSync(pack, gzipSync(rows.map((row) => JSON.stringify(row)).join('\n') + '\n'));
  const run = spawnSync('python3', [script, join(work, `out-${name}`), pack], { encoding: 'utf8' });
  return { status: run.status, stderr: run.stderr };
}

const hideRow = {
  id: firstId,
  title: 'Test',
  author: 'Test',
  language: 'en',
  source_url: firstSource,
  details_only: true,
  flags_only: true,
  chapters: [],
  hidden_in_countries: everyCountry,
};

const withdrawRow = {
  id: firstId,
  title: 'Test',
  author: 'Test',
  language: 'en',
  source_url: firstSource,
  withdraw: 'not offered on the site',
  chapters: [],
};

afterAll(() => rmSync(work, { recursive: true, force: true }));

describe('keep-hidden-ids.txt', () => {
  it('lists each work with an id, a source address and a page code', () => {
    expect(listed.length).toBeGreaterThan(0);
    for (const fields of listed) expect(fields).toHaveLength(3);
  });

  it('accepts a flags_only row that hides a listed work in every country', () => {
    expect(build('hide', [hideRow]).status).toBe(0);
  });

  it('accepts a withdraw row for a listed work', () => {
    expect(build('withdraw', [withdrawRow]).status).toBe(0);
  });

  it.each([
    ['a withdraw row with chapters', { ...withdrawRow, chapters: [{ title: 'I', body: 'Test.' }] }],
    ['a withdraw row with a rating', { ...withdrawRow, rating: '13_plus' }],
    ['a withdraw row without its text', { ...withdrawRow, withdraw: '' }],
    ['a full row', { ...hideRow, flags_only: undefined, chapters: [{ title: 'I', body: 'Test.' }] }],
    ['a row hidden in one country only', { ...hideRow, hidden_in_countries: ['SE'] }],
    ['a details row with a rating', { ...hideRow, rating: '13_plus' }],
    ['the same book under another id', { ...hideRow, id: 'en-test-other-id', chapters: [{ title: 'I', body: 'Test.' }], flags_only: undefined }],
    ['a rating order by its address', { rating_by_address: { slug: `test-${firstCode}`, title: 'Test', from: '18_plus', to: '13_plus', reason: 'test' } }],
    ['a chapter-title order by its address', { chapter_title_by_address: { slug: `test-${firstCode}`, title: 'Test', language: 'en', chapters: [{ number: 1, from: 'I', to: 'One' }], reason: 'test' } }],
  ])('stops the build on %s', (name, row) => {
    const run = build(String(name).replace(/\W+/g, '-'), [row]);
    expect(run.status).not.toBe(0);
    expect(run.stderr).toContain('stays hidden in every country');
  });
});
