/**
 * ratingNames: fails the build when an old rating name comes back (story S1-E3-15).
 *
 * People see three names on every screen, email and app: Everyone, Young Adult and Adult, in
 * Romanian „Pentru toți", „Young Adult" and „Adulți" (Robert, 3 Dec 2026). The four stored ratings
 * and the age rules behind them stay. A person's age may be written in words, such as "18 and
 * over"; the short forms "13+", "16+" and "18+" were rating names, so no text may use them.
 *
 * Who runs it: `npm test`. What it reads: src/locales and the code in src.
 */
import { readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';

import { describe, expect, it } from 'vitest';

import enWriting from '@/locales/en/writing.json';
import roWriting from '@/locales/ro/writing.json';

/** The four old names, in both languages. */
const oldRatingName = /all ages|toate vârstele|(?<!\d)1[368]\+/i;

/** An old name as a whole text in the code: '13+', "All ages" or >18+<. */
const oldNameInCode = /['"`>](All ages|Toate vârstele|1[368]\+)['"`<]/;

/**
 * Every file under a folder with one of the endings.
 *
 * @param folder - the folder, from the repository root
 * @param endings - such as '.json'
 * @returns the file paths
 */
function filesUnder(folder: string, endings: readonly string[]): string[] {
  return readdirSync(folder, { recursive: true, encoding: 'utf8' })
    .filter((path) => endings.some((ending) => path.endsWith(ending)))
    .map((path) => join(folder, path));
}

/**
 * The lines of some files that match a pattern.
 *
 * @param paths - the files
 * @param pattern - what to look for
 * @returns "file: line" for each match
 */
function linesMatching(paths: readonly string[], pattern: RegExp): string[] {
  return paths.flatMap((path) =>
    readFileSync(path, 'utf8')
      .split('\n')
      .filter((line) => pattern.test(line))
      .map((line) => `${path}: ${line.trim()}`),
  );
}

describe('the rating names', () => {
  it('are Everyone, Young Adult and Adult, and both open ratings share one name', () => {
    expect(enWriting.rating).toEqual({
      all_ages: 'Everyone',
      '13_plus': 'Everyone',
      '16_plus': 'Young Adult',
      '18_plus': 'Adult',
    });
    expect(roWriting.rating).toEqual({
      all_ages: 'Pentru toți',
      '13_plus': 'Pentru toți',
      '16_plus': 'Young Adult',
      '18_plus': 'Adulți',
    });
  });

  it('no English or Romanian text uses an old rating name', () => {
    const texts = [
      ...filesUnder('src/locales/en', ['.json']),
      ...filesUnder('src/locales/ro', ['.json']),
    ];
    expect(texts.length).toBeGreaterThan(20);
    expect(linesMatching(texts, oldRatingName)).toEqual([]);
  });

  it('no code in src writes an old rating name by itself', () => {
    const code = filesUnder('src', ['.ts', '.tsx']).filter((path) => !path.includes('.test.'));
    expect(linesMatching(code, oldNameInCode)).toEqual([]);
  });
});
