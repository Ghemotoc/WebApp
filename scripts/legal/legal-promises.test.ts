/**
 * Tests for the promise register (bundle FAQ-LEGAL-1; Robert, 4 Dec 2026).
 * They fail the build when a legal draft (content/legal/, both languages, or
 * after-the-invited-test.json) changes without someone checking the promises the website repeats,
 * and when a row of content/legal/promises.json is incomplete.
 * Who runs it: Vitest (`npm test`), in CI on every pull request.
 */
import { mkdtempSync, writeFileSync, mkdirSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

import { describe, expect, it } from 'vitest';

import {
  legalFingerprint,
  promisesFileName,
  readPromiseRegister,
  registerProblems,
} from './legal-promises';

describe('the promise register', () => {
  it('is stamped for the legal drafts as they are, so a legal change gets a FAQ check', () => {
    const register = readPromiseRegister();
    // When this fails: a legal file changed. Check each promise in content/legal/promises.json
    // against the change, fix the website rows it lists (in a migration or Staff > Website),
    // then run `npm run promises:stamp`.
    expect(
      register.legalFingerprint,
      'content/legal changed: check content/legal/promises.json, then run npm run promises:stamp',
    ).toBe(legalFingerprint());
  });

  it('has a complete row for every promise', () => {
    expect(registerProblems(readPromiseRegister())).toEqual([]);
  });

  it('names a promise for each question that repeats a legal rule', () => {
    const keys = readPromiseRegister().promises.flatMap((promise) =>
      promise.pages.filter((page) => page.kind === 'question').map((page) => page.key),
    );
    for (const key of [
      'who-can-join',
      'age-check',
      'ai-training',
      'how-do-ads-work',
      'is-it-free',
    ]) {
      expect(keys).toContain(key);
    }
  });
});

describe('the legal fingerprint', () => {
  /** A small legal folder of its own, so the test never touches the real drafts. */
  function sampleFolder(): string {
    const folder = mkdtempSync(join(tmpdir(), 'legal-'));
    mkdirSync(join(folder, 'ro'));
    writeFileSync(join(folder, '01-terms.md'), '# Terms\n');
    writeFileSync(join(folder, 'ro', '01-terms.md'), '# Termeni\n');
    writeFileSync(join(folder, promisesFileName), '{}');
    return folder;
  }

  it('changes when a draft changes, in either language', () => {
    const folder = sampleFolder();
    const before = legalFingerprint(folder);
    writeFileSync(join(folder, 'ro', '01-terms.md'), '# Termeni noi\n');
    expect(legalFingerprint(folder)).not.toBe(before);
  });

  it('ignores the register itself, so stamping it keeps the fingerprint', () => {
    const folder = sampleFolder();
    const before = legalFingerprint(folder);
    writeFileSync(join(folder, promisesFileName), '{"legalFingerprint": "x"}');
    expect(legalFingerprint(folder)).toBe(before);
  });

  it('finds an incomplete promise', () => {
    const problems = registerProblems({
      _about: '',
      legalFingerprint: '',
      promises: [{ id: 'a', promise: '', legal: [], switch: 'nope', decision: '', pages: [] }],
    });
    expect(problems).toEqual([
      'a: says no promise',
      'a: names no decision',
      'a: points to no legal section',
      'a: unknown switch "nope"',
      'a: lists no website row that repeats it',
    ]);
  });
});
