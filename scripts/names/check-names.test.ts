/**
 * check-names: guards the way the names for characters reach the database (S1-E3-28).
 *
 * What it checks: the files in content/names/ are ready to load; check-names.py stops at each kind
 * of damage and names the line; and the workflow "Load names" runs only from main, only when a
 * person types LOAD NAMES, and only after the files were checked.
 * Who runs it: Vitest (npm test, the "scripts" project). What it calls: python3 with
 * scripts/names/check-names.py, on copies of small files in a temporary folder.
 */
import { spawnSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

import { afterEach, beforeEach, describe, expect, it } from 'vitest';

const script = join(process.cwd(), 'scripts/names/check-names.py');
const workflow = readFileSync(join(process.cwd(), '.github/workflows/load-names.yml'), 'utf8');

/** One real language with its words, so the small files pass the check of the languages. */
const oneLanguage = readFileSync(
  join(process.cwd(), 'content/names/languages.jsonl'),
  'utf8',
).split('\n')[0];

/** Small files without a problem; each test damages one of them. */
const goodFiles: Record<string, string> = {
  'first-names.csv': 'name,languages,never_random\nStella,Afrikaans,\nMatei,,yes\n',
  'last-names.csv': 'name,languages,never_random\nvon der Mühll,German,\nPopescu,Romanian,\n',
  'removed-last-names.csv': 'name\nExampleson\n',
  'languages.jsonl': `${oneLanguage}\n`,
  'meaning-words.jsonl': '{"en":"star","ro":"stea"}\n',
  'search-words.csv': 'meaning,language,words\nstar,ro,steluță astru\n',
  'wrong-languages.csv': 'name,language\nStella,Arabic\n',
  'first-name-meanings.csv':
    'name,meaning,is_uncertain,source\nStella,star,,https://example.org/stella\n',
};

let folder = '';

/** Runs the check on a folder; two names are enough there. */
function check(...parameters: string[]) {
  return spawnSync('python3', ['-B', script, ...parameters], { encoding: 'utf8' });
}

/** Writes the small files with one of them changed, and runs the check on them. */
function checkWith(fileName: string, text: string) {
  for (const [name, good] of Object.entries({ ...goodFiles, [fileName]: text })) {
    writeFileSync(join(folder, name), good);
  }
  return check(folder, '2');
}

describe('the names for characters, before they are loaded', () => {
  beforeEach(() => {
    folder = mkdtempSync(join(tmpdir(), 'names-'));
  });
  afterEach(() => rmSync(folder, { recursive: true }));

  it('stops when a language that we found to be wrong comes back', () => {
    const answer = checkWith('wrong-languages.csv', 'name,language\nStella,Afrikaans\n');
    expect(answer.status).toBe(1);
    expect(answer.stderr).toContain('Stella is not Afrikaans');
  });

  it('finds no problem in the files of the repository', () => {
    const answer = check();
    expect(answer.stderr).toBe('');
    expect(answer.status).toBe(0);
  });

  it('accepts small files without a problem', () => {
    expect(checkWith('first-names.csv', goodFiles['first-names.csv'] ?? '').status).toBe(0);
  });

  it('takes Georgian first names, whose alphabet has no capitals (S1-E3-34)', () => {
    const names = 'name,languages,never_random\nStella,Afrikaans,\nნინო,Georgian,\n';
    expect(checkWith('first-names.csv', names).status).toBe(0);
  });

  it.each([
    [
      'a last name that was taken out and came back',
      'last-names.csv',
      'name,languages,never_random\nPopescu,Romanian,\nEXAMPLESON,English,\n',
      'line 3: EXAMPLESON was taken out',
    ],
    [
      'a removed name with a space that would hide it from the loader',
      'removed-last-names.csv',
      'name\nExampleson \n',
      'removed-last-names.csv, line 2: write one name',
    ],
    [
      'two removed names in one line',
      'removed-last-names.csv',
      'name\nExampleson,Samplesen\n',
      'removed-last-names.csv, line 2: write one name',
    ],
    [
      'a removed name that is there twice',
      'removed-last-names.csv',
      'name\nExampleson\nexampleson\n',
      'line 3: exampleson is in the list twice',
    ],
    [
      'a list of last names that was cut off',
      'last-names.csv',
      'name,languages,never_random\nPopescu,Romanian,\n',
      'last-names.csv: 1 names, expected at least 2',
    ],
    [
      'a name that is there twice',
      'first-names.csv',
      'name,languages,never_random\nA,,\nA,,\n',
      'line 3: A is in the list twice',
    ],
    [
      'a list that was cut off',
      'first-names.csv',
      'name,languages,never_random\nA,,\n',
      '1 names, expected at least 2',
    ],
    [
      'a word that is no first name',
      'first-names.csv',
      'name,languages,never_random\nStella,,\nfrançais,French,\nUlfsdotter,Swedish,\n',
      'français is no first name',
    ],
    ['a wrong column', 'first-names.csv', 'name,language\nA,\nB,\n', 'the columns must be'],
    ['a line that is not JSON', 'languages.jsonl', '{"label":\n', 'line 1: not a JSON object'],
    [
      'a language without its words',
      'languages.jsonl',
      '{"label":"Elvish","slug":"elvish"}\n',
      'Elvish: the words',
    ],
    [
      'a meaning without a source',
      'first-name-meanings.csv',
      'name,meaning,is_uncertain,source\nStella,star,,\n',
      'the source must be a link',
    ],
    [
      'a meaning of an unknown name',
      'first-name-meanings.csv',
      'name,meaning,is_uncertain,source\nNobody,star,,https://example.org\n',
      'not in the list of names',
    ],
    [
      'a meaning and a doubt in one row',
      'first-name-meanings.csv',
      'name,meaning,is_uncertain,source\nStella,star,yes,https://example.org\n',
      'never both',
    ],
    [
      'search words for an unknown meaning',
      'search-words.csv',
      'meaning,language,words\nmoon,ro,lunar\n',
      'search-words.csv, line 2: the meaning is not in meaning-words.jsonl',
    ],
    [
      'search words with a comma',
      'search-words.csv',
      'meaning,language,words\nstar,ro,"astru, stelar"\n',
      'one space between them, without commas',
    ],
  ])('stops at %s and says where', (_damage, fileName, text, message) => {
    const answer = checkWith(fileName, text);
    expect(answer.status).toBe(1);
    expect(answer.stderr).toContain(message);
    expect(answer.stderr).toContain('Nothing was loaded.');
  });
});

describe('the loader', () => {
  const loader = readFileSync(join(process.cwd(), 'scripts/names/load-names.sql'), 'utf8');

  it('takes out the removed last names, never a first name, and then writes the pages again', () => {
    const removes = loader.match(/delete from public\.character_names as known[^;]*;/g) ?? [];
    expect(removes).toHaveLength(1);
    expect(removes[0]).toContain("known.kind = 'last'");
    expect(removes[0]).toContain('using loaded_removed');
    expect(loader.indexOf('select public.refresh_character_names()')).toBeGreaterThan(
      loader.indexOf(removes[0] ?? 'nothing'),
    );
  });
});

describe('the workflow "Load names"', () => {
  it('runs only when a person starts it from main and types LOAD NAMES', () => {
    expect(workflow).toContain("if: github.ref == 'refs/heads/main'");
    expect(workflow).toContain('if [ "$CONFIRM" != "LOAD NAMES" ]');
    expect(workflow).not.toMatch(/^ {2}(push|schedule|pull_request):/m);
  });

  it('checks the files before it loads them', () => {
    const checked = workflow.indexOf('run: python3 scripts/names/check-names.py');
    expect(checked).toBeGreaterThan(0);
    expect(workflow.indexOf('--file scripts/names/load-names.sql')).toBeGreaterThan(checked);
  });

  it('never prints the secret', () => {
    expect(workflow).not.toMatch(/echo[^\n]*\$\{?DATABASE_URL/);
  });
});
