/**
 * Tests for the two generators behind the username checks (story S1-E2-04):
 * scripts/build-confusables-migration.ts and scripts/build-word-list-migration.ts.
 * The last test also proves the committed word-list migration matches the lists in content/,
 * so a list can't change without its migration.
 */
import { readdirSync, readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { describe, expect, it } from 'vitest';

import {
  buildConfusablesMigration,
  parseConfusablesJson,
  parseConfusablesText,
} from './build-confusables-migration';
import { interfaceLanguages } from '../src/schemas/interfaceLanguages';

import { buildWordListMigration, parseWordList, readWordLists } from './build-word-list-migration';

describe('the look-alike characters migration', () => {
  it('reads Unicode’s confusables.txt lines and skips comments', () => {
    const fileText =
      '# comment\n0430 ;\t0061 ;\tMA\t# ( а → a ) CYRILLIC SMALL LETTER A\n\n006D ;\t0072 006E ;\tMA\n';
    expect(parseConfusablesText(fileText)).toEqual([
      { sourceText: 'а', prototypeText: 'a' },
      { sourceText: 'm', prototypeText: 'rn' },
    ]);
  });

  it('reads the JSON form of the same list', () => {
    expect(parseConfusablesJson('{"0": "O"}')).toEqual([{ sourceText: '0', prototypeText: 'O' }]);
  });

  it('doubles single quotes so a quote-like character can’t break the SQL', () => {
    const sql = buildConfusablesMigration([{ sourceText: 'ʼ', prototypeText: "'" }], '10.0.0');
    expect(sql).toContain("('ʼ', '''')");
  });

  it('refuses a character listed twice', () => {
    const pair = { sourceText: 'а', prototypeText: 'a' };
    expect(() => buildConfusablesMigration([pair, pair], '10.0.0')).toThrow('appears twice');
  });
});

describe('the swearword list migration', () => {
  it('reads words, whole-word entries and comments', () => {
    expect(parseWordList('# note\nword\n=short # inline\n\n', 'en')).toEqual([
      { language: 'en', word: 'word', matchRule: 'anywhere' },
      { language: 'en', word: 'short', matchRule: 'whole_word' },
    ]);
  });

  it('refuses a word with a space or a quote, which would be a typing mistake', () => {
    expect(() => parseWordList('two words\n', 'en')).toThrow('quote or a space');
    expect(() => parseWordList("it's\n", 'en')).toThrow('quote or a space');
  });

  it('refuses a word listed twice in one language', () => {
    const entry = { language: 'ro', word: 'abc', matchRule: 'anywhere' as const };
    expect(() => buildWordListMigration([entry, entry])).toThrow('appears twice');
  });

  it('replaces only the named lists when some are named', () => {
    const entry = { language: 'sv', word: 'abc', matchRule: 'anywhere' as const };
    expect(buildWordListMigration([entry], ['sv', 'da'])).toContain(
      "delete from public.username_word_lists where language in ('sv', 'da');",
    );
    expect(buildWordListMigration([entry])).toContain('delete from public.username_word_lists;');
  });

  it('every language of the site has a list', () => {
    const listsFolder = fileURLToPath(new URL('../content/username-word-lists', import.meta.url));
    const listed = new Set(readWordLists(listsFolder).map((entry) => entry.language));
    expect([...listed].sort()).toEqual([...interfaceLanguages].sort());
  });

  it.each(interfaceLanguages)('the committed migration matches the list for %s', (language) => {
    // Step 1: the newest word-list migration that writes this language (S1-E18-04: a migration can
    // hold only some lists).
    const migrationsFolder = fileURLToPath(new URL('../supabase/migrations', import.meta.url));
    const rowStart = `  ('${language}', `;
    const newest = readdirSync(migrationsFolder)
      .filter((fileName) => fileName.endsWith('_username_word_lists.sql'))
      .sort()
      .map((fileName) => readFileSync(`${migrationsFolder}/${fileName}`, 'utf8'))
      .filter((text) => text.includes(rowStart))
      .at(-1);
    // Step 2: its rows for the language are the rows the list would generate now.
    const rowsOf = (text: string) =>
      text
        .split('\n')
        .filter((line) => line.startsWith(rowStart))
        .map((line) => line.replace(/[,;]$/, ''));
    const listsFolder = fileURLToPath(new URL('../content/username-word-lists', import.meta.url));
    const words = readWordLists(listsFolder).filter((entry) => entry.language === language);
    expect(rowsOf(newest ?? '')).toEqual(rowsOf(buildWordListMigration(words, [language])));
  });
});
