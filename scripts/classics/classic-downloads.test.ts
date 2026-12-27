/**
 * classic-downloads: guards the way a checked classic is marked as ready for downloads (S1-E5-31).
 *
 * What it checks: word-check.py works out the same fingerprint as public.classic_text_fingerprint()
 * (the shared case below is also in 706-classic-downloads.test.sql); mark-checked.py takes only a
 * list it understands and writes nothing else; and the workflow runs only when a person types MARK
 * or COUNT, never beside a load.
 * Who runs it: Vitest (npm test, the "scripts" project). What it calls: python3 with both scripts.
 */
import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';

import { describe, expect, it } from 'vitest';

/** Runs a few lines of Python with word-check.py or mark-checked.py loaded as `script`. */
function runWithScript(fileName: string, code: string): string {
  const loader = [
    'import importlib.util, json, sys',
    `spec = importlib.util.spec_from_file_location("script", sys.argv[1])`,
    'script = importlib.util.module_from_spec(spec)',
    'spec.loader.exec_module(script)',
    code,
  ].join('\n');
  const path = join(process.cwd(), 'scripts/classics', fileName);
  return execFileSync('python3', ['-I', '-B', '-c', loader, path], { encoding: 'utf8' }).trim();
}

/** What mark-checked.py makes of one line of its list, as JSON. */
function readBook(line: string): unknown {
  return JSON.parse(
    runWithScript(
      'mark-checked.py',
      `print(json.dumps(script.read_book(json.loads(${JSON.stringify(JSON.stringify(line))}))))`,
    ),
  );
}

const bookId = '00000706-0000-4000-8000-000000000002';
const fingerprint = 'a'.repeat(64);

describe('marking the checked classics', () => {
  it('works out the fingerprint by the same recipe as the database', () => {
    // The shared case: two chapters, with Romanian letters.
    const md5 = (text: string) => createHash('md5').update(text, 'utf8').digest('hex');
    const lines = [1, 2].map(
      (place) => `${place}:${md5(`Capitolul ${place}\nText cu ș și ț, ${place}.`)}`,
    );
    const expected = createHash('sha256').update(lines.join('\n'), 'utf8').digest('hex');
    const fromPython = runWithScript(
      'word-check.py',
      [
        'texts = {2: "Text cu ș și ț, 2.", 1: "Text cu ș și ț, 1."}',
        'print(script.book_fingerprint({p: script.md5(f"Capitolul {p}", t) for p, t in texts.items()}))',
      ].join('\n'),
    );
    expect(fromPython).toBe(expected);
  });

  it('reads a book that passed, one that failed and one with a confirmed fact', () => {
    expect(readBook(`${bookId}\t${fingerprint}`)).toEqual([bookId, fingerprint, null, []]);
    expect(readBook(`${bookId}\t${fingerprint}\ttext_fault`)).toEqual([
      bookId,
      fingerprint,
      'text_fault',
      [],
    ]);
    expect(readBook(`${bookId}\t${fingerprint}\tyes\tpublic_domain_edition,ancient_work`)).toEqual([
      bookId,
      fingerprint,
      null,
      ['public_domain_edition', 'ancient_work'],
    ]);
  });

  it('refuses a line with anything it does not know', () => {
    for (const line of [
      `${bookId}\tshort`,
      `not-a-book\t${fingerprint}`,
      `${bookId}\t${fingerprint}\tbecause`,
      `${bookId}\t${fingerprint}\tyes\tdrop table`,
      `${bookId}'\t${fingerprint}`,
      `${bookId}\t${fingerprint}\tyes\t\tmore`,
    ]) {
      expect(readBook(line)).toBeNull();
    }
  });

  it('runs only when a person types MARK or COUNT, and never beside a load', () => {
    const workflow = readFileSync(
      join(process.cwd(), '.github/workflows/mark-checked.yml'),
      'utf8',
    );
    expect(workflow).toContain('workflow_dispatch:');
    expect(workflow).not.toMatch(/^\s+(push|schedule|pull_request):/m);
    expect(workflow).toContain('[ "$CONFIRM" = "MARK" ] || [ "$CONFIRM" = "COUNT" ]');
    expect(workflow).toContain('group: load-classics');
  });
});
