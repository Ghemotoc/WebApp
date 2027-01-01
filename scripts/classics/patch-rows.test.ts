/**
 * patch-rows: build-load-sql.py accepts a "patch" row (load-classic.sql Step 1b3) only when it can carry
 * no text: the fields that find the work, no chapters, and per chapter a position, two md5s and changes
 * of at most 30 characters each that don't overlap. The rows here are made up for the test.
 * Who runs it: Vitest (npm test, the "scripts" project); it calls python3.
 */
import { spawnSync } from 'node:child_process';
import { mkdtempSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { gzipSync } from 'node:zlib';

import { afterAll, describe, expect, it } from 'vitest';

const script = join(process.cwd(), 'scripts/classics/build-load-sql.py');
const work = mkdtempSync(join(tmpdir(), 'patch-rows-'));
afterAll(() => rmSync(work, { recursive: true, force: true }));

function build(name: string, rows: object[]): number | null {
  const pack = join(work, `works-${name}.jsonl.gz`);
  writeFileSync(pack, gzipSync(rows.map((row) => JSON.stringify(row)).join('\n') + '\n'));
  return spawnSync('python3', [script, join(work, `out-${name}`), pack], { encoding: 'utf8' }).status;
}

const a = '0123456789abcdef0123456789abcdef';
const b = 'fedcba9876543210fedcba9876543210';
const row = {
  id: 'test-patch', title: 'Test', author: 'Test', language: 'en', source_url: 'https://example.org/test',
  patch: [{ position: 1, before_md5: a, after_md5: b, changes: [[10, 'l', 'f'], [40, ' \n', ' ']] }], chapters: [],
};
const entry = row.patch[0];

describe('patch rows', () => {
  it('accepts a patch row with small changes', () => {
    expect(build('ok', [row])).toBe(0);
  });
  it('stops a change longer than 30 characters', () => {
    expect(build('long', [{ ...row, patch: [{ ...entry, changes: [[10, 'x', 'y'.repeat(31)]] }] }])).not.toBe(0);
  });
  it('stops a row that carries chapters or other fields', () => {
    expect(build('chapters', [{ ...row, chapters: [{ title: 'One', body: 'Text.' }] }])).not.toBe(0);
    expect(build('blurb', [{ ...row, blurb: 'A blurb.' }])).not.toBe(0);
  });
  it('stops overlapping changes, a bad md5 and the same md5 twice', () => {
    expect(build('overlap', [{ ...row, patch: [{ ...entry, changes: [[10, 'abc', 'x'], [11, 'b', 'y']] }] }])).not.toBe(0);
    expect(build('md5', [{ ...row, patch: [{ ...entry, before_md5: 'nope' }] }])).not.toBe(0);
    expect(build('same', [{ ...row, patch: [{ ...entry, after_md5: a }] }])).not.toBe(0);
  });
  it('stops a chapter named twice and a change with extra parts', () => {
    expect(build('twice', [{ ...row, patch: [entry, entry] }])).not.toBe(0);
    expect(build('extra', [{ ...row, patch: [{ ...entry, changes: [[10, 'l', 'f', 'more']] }] }])).not.toBe(0);
  });
});

describe('patch rows without revision', () => {
  const numbered = { ...row, no_revision: true, patch: [{ ...entry, changes: [[0, '\\1', '1\\'], [20, '\\11', '11\\']] }] };
  it('accepts a numbered line moved whole', () => {
    expect(build('norev-ok', [numbered])).toBe(0);
  });
  it('stops any other change, a piece cut in two and a no_revision that is not true', () => {
    expect(build('norev-letter', [{ ...numbered, patch: [{ ...entry, changes: [[10, 'l', 'f']] }] }])).not.toBe(0);
    expect(build('norev-split', [{ ...numbered, patch: [{ ...entry, changes: [[0, '\\', '1'], [2, '1', '\\']] }] }])).not.toBe(0);
    expect(build('norev-other', [{ ...numbered, patch: [{ ...entry, changes: [[0, '\\1', '2\\']] }] }])).not.toBe(0);
    expect(build('norev-false', [{ ...numbered, no_revision: false }])).not.toBe(0);
  });
});

describe('patch rows joining line ends without revision', () => {
  const lines = { ...row, no_revision: 'line_ends', patch: [{ ...entry, changes: [[10, '  \n', ' '], [80, '  \n', ' ']] }] };
  it('accepts two spaces and a new line turned into one space', () => {
    expect(build('lines-ok', [lines])).toBe(0);
  });
  it('stops any other change, a change at the very start, another no_revision word and a language without spaces', () => {
    expect(build('lines-letter', [{ ...lines, patch: [{ ...entry, changes: [[10, 'l', 'f']] }] }])).not.toBe(0);
    expect(build('lines-one-space', [{ ...lines, patch: [{ ...entry, changes: [[10, ' \n', ' ']] }] }])).not.toBe(0);
    expect(build('lines-empty', [{ ...lines, patch: [{ ...entry, changes: [[10, '  \n', '']] }] }])).not.toBe(0);
    expect(build('lines-start', [{ ...lines, patch: [{ ...entry, changes: [[0, '  \n', ' ']] }] }])).not.toBe(0);
    expect(build('lines-number', [{ ...lines, patch: [{ ...entry, changes: [[0, '\\1', '1\\']] }] }])).not.toBe(0);
    expect(build('lines-word', [{ ...lines, no_revision: 'joins' }])).not.toBe(0);
    expect(build('lines-zh', [{ ...lines, language: 'zh' }])).not.toBe(0);
    expect(build('lines-th', [{ ...lines, language: 'th' }])).not.toBe(0);
  });
});

describe('the line-end rule (dec-load/line_ends.py, the same as load-classic.sql Step 1b3)', () => {
  const rule = join(process.cwd(), 'scripts/classics/dec-load');
  function mayJoin(before: string, after: string): boolean {
    const result = spawnSync('python3', ['-c', 'import sys, json; sys.path.insert(0, sys.argv[1]); from line_ends import may_join; print(json.dumps(may_join(sys.argv[2], sys.argv[3])))', rule, before, after], { encoding: 'utf8' });
    expect(result.status).toBe(0);
    return JSON.parse(result.stdout) as boolean;
  }
  it('refuses a list, a numbered line, a backslash, a divider, a table and a heading at the start of the next line', () => {
    for (const after of ['1. a', '1\\. Etimologia', '\\- a', '***', '---', '* * *', '- a', '+ a', '2) b', '# a', '> a', '![x](y)', '| a |', '===\nand so', ' a']) {
      expect(mayJoin('x', after), after).toBe(false);
    }
  });
  it('refuses a line end after a hyphen, a dash or a soft hyphen', () => {
    for (const before of ['-', '\u2010', '\u2011', '\u2013', '\u2014', '\u00ad', ' ', '']) {
      expect(mayJoin(before, 'and so'), JSON.stringify(before)).toBe(false);
    }
  });
  it('accepts a line inside a sentence, also one that starts with emphasis', () => {
    expect(mayJoin('x', 'and so')).toBe(true);
    expect(mayJoin('x', '*word* then')).toBe(true);
  });
});

describe('rows that move text (load-classic.sql Step 3m)', () => {
  const whole = (id: string, title: string, extra: object = {}) => ({
    id, title, author: 'Test', author_died: 1850, language: 'en', kind: 'novel', first_published: 1840,
    source_title: 'Test', source_url: `https://example.org/${id}`, category: 'fiction', rating: '13_plus', blurb: 'A made-up book.',
    chapters: [{ title: 'One', body: 'Short text one.' }, { title: 'Two', body: 'Short text two.' }], ...extra,
  });
  function books(name: string): string[][] {
    expect(build(name, [whole('a', 'Book A'), whole('b', 'Book B', { moves_from: 2, moves_md5: a }), whole('c', 'Book C', { moves_from: 1 }), whole('d', 'Book D')])).toBe(0);
    const out = join(work, `out-${name}`);
    return readdirSync(out).sort().map((file) => [...readFileSync(join(out, file), 'utf8').matchAll(/"title": "(Book [A-D])"/g)].map((m) => m[1]));
  }
  it('gives each book that moves text parts of its own, and the others share', () => {
    const parts = books('moves');
    expect(parts).toEqual([['Book A'], ['Book B'], ['Book C'], ['Book D']]);
  });
  it('stops a moves_from that is not a chapter number and a moves_md5 that is not an md5', () => {
    expect(build('moves-bad', [whole('b', 'Book B', { moves_from: 3 })])).not.toBe(0);
    expect(build('moves-md5', [whole('b', 'Book B', { moves_from: 1, moves_md5: 'nope' })])).not.toBe(0);
    expect(build('moves-md5-alone', [whole('b', 'Book B', { moves_md5: a })])).not.toBe(0);
  });
});

describe('the prose paragraph rule (dec-load/build_decproselines.py)', () => {
  const folder = join(process.cwd(), 'scripts/classics/dec-load');
  function prose(lines: string[]): boolean {
    const result = spawnSync('python3', ['-c', 'import sys, json; sys.path.insert(0, sys.argv[1]); from build_decproselines import prose_paragraph; print(json.dumps(prose_paragraph(json.loads(sys.argv[2]))))', folder, JSON.stringify(lines)], { encoding: 'utf8' });
    expect(result.status, result.stderr).toBe(0);
    return JSON.parse(result.stdout) as boolean;
  }
  it('joins wrapped prose and keeps verse in a script without capitals', () => {
    expect(prose(['The road ran on past the old mill and the small house by the  ', 'river, where nobody had lived for many a long year, and  ', 'then into the wood.'])).toBe(true);
    expect(prose(['שִׁיר הַשִּׁירִים אֲשֶׁר לִשְׁלֹמֹה יִשָּׁקֵנִי מִנְּשִׁיקוֹת פִּיהוּ כִּי  ', 'טוֹבִים דֹּדֶיךָ מִיָּיִן לְרֵיחַ שְׁמָנֶיךָ טוֹבִים שֶׁמֶן תּוּרַק  ', 'שְׁמֶךָ עַל כֵּן עֲלָמוֹת אֲהֵבוּךָ'])).toBe(false);
  });
});
