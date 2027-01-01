/**
 * check-prompts: guards the way the writing prompts reach the database (S1-E11-129).
 *
 * What it checks: content/prompts/prompts.jsonl is ready to load, and every topic in it has a page;
 * check-prompts.py stops at each kind of damage and names the prompt; and the workflow "Load prompts"
 * runs only from main, only when a person types LOAD PROMPTS, and only after the file was checked.
 * Who runs it: Vitest (npm test, the "scripts" project). What it calls: python3 with
 * scripts/prompts/check-prompts.py, on small files in a temporary folder.
 */
import { spawnSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

import { afterEach, beforeEach, describe, expect, it } from 'vitest';

import { topicsOfKind, type WritingKind } from '../../src/lib/promptLibrary';

const script = join(process.cwd(), 'scripts/prompts/check-prompts.py');
const workflow = readFileSync(join(process.cwd(), '.github/workflows/load-prompts.yml'), 'utf8');

/** A prompt without a problem; each test damages one part of it. */
const goodPrompt = {
  number: 1,
  kind: 'poem',
  topic: 'small-things',
  is_first_view: false,
  is_listed: true,
  names: { en: 'The last button', ro: 'Ultimul nasture' },
  words: { en: 'A button falls off. Where does it go?', ro: 'Cade un nasture. Unde ajunge?' },
};

let folder = '';

/** Writes the lines to a file and runs the check on it; one prompt is enough there. */
function checkLines(...lines: string[]) {
  const file = join(folder, 'prompts.jsonl');
  writeFileSync(file, `${lines.join('\n')}\n`);
  return spawnSync('python3', ['-B', script, file, '1'], { encoding: 'utf8' });
}

describe('the writing prompts, before they are loaded', () => {
  beforeEach(() => {
    folder = mkdtempSync(join(tmpdir(), 'prompts-'));
  });
  afterEach(() => rmSync(folder, { recursive: true }));

  it('finds no problem in the file of the repository', () => {
    const answer = spawnSync('python3', ['-B', script], { encoding: 'utf8' });
    expect(answer.stderr).toBe('');
    expect(answer.status).toBe(0);
  });

  it('has a page for the topic of every prompt that the pages show', () => {
    const homeless = readFileSync(join(process.cwd(), 'content/prompts/prompts.jsonl'), 'utf8')
      .split('\n')
      .filter((line) => line !== '')
      .map((line) => JSON.parse(line) as typeof goodPrompt)
      .filter((prompt) => prompt.is_listed)
      .filter(({ kind, topic }) => {
        const topics: readonly string[] = topicsOfKind[kind as WritingKind];
        return !topics.includes(topic);
      });
    expect(homeless).toEqual([]);
  });

  it('accepts a small file without a problem', () => {
    expect(checkLines(JSON.stringify(goodPrompt)).status).toBe(0);
  });

  it.each([
    ['another kind', { kind: 'essay' }, 'the kind is story, poem or play'],
    ['a topic with a space', { topic: 'small things' }, 'the topic is the last part'],
    ['a mark in words', { is_listed: 'yes' }, 'is_first_view and is_listed are true or false'],
    ['no English', { names: { ro: 'Nasture' } }, 'names needs English'],
    ['a long name', { names: { en: 'n'.repeat(41) } }, 'names has 1 to 40 signs'],
    ['words without a name', { names: { en: 'The last button' } }, 'words without a name'],
    ['a column too many', { author: 'Nobody' }, 'it must have exactly'],
  ])('stops at %s and says which prompt', (_damage, change, message) => {
    const answer = checkLines(JSON.stringify({ ...goodPrompt, ...change }));
    expect(answer.status).toBe(1);
    expect(answer.stderr).toContain(`Prompt 1: `);
    expect(answer.stderr).toContain(message);
    expect(answer.stderr).toContain('Nothing was loaded.');
  });

  it('stops at a number that is there twice and at a line that is not JSON', () => {
    const line = JSON.stringify(goodPrompt);
    expect(checkLines(line, line).stderr).toContain('Line 2: the number is missing, or is there twice');
    expect(checkLines(line, '{"number":').stderr).toContain('Line 2: not a JSON object');
  });
});

describe('the workflow "Load prompts"', () => {
  it('runs only when a person starts it from main and types LOAD PROMPTS', () => {
    expect(workflow).toContain("if: github.ref == 'refs/heads/main'");
    expect(workflow).toContain('if [ "$CONFIRM" != "LOAD PROMPTS" ]');
    expect(workflow).not.toMatch(/^ {2}(push|schedule|pull_request):/m);
  });

  it('checks the file before it loads it, and never prints the secret', () => {
    const checked = workflow.indexOf('run: python3 scripts/prompts/check-prompts.py');
    expect(checked).toBeGreaterThan(0);
    expect(workflow.indexOf('--file scripts/prompts/load-prompts.sql')).toBeGreaterThan(checked);
    expect(workflow).not.toMatch(/echo[^\n]*\$\{?DATABASE_URL/);
  });
});
