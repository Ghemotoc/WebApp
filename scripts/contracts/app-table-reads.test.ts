/**
 * Checks every table read in the apps against the database: each column and joined table the
 * Kotlin code asks for must exist (S1-E16-58).
 *
 * Why: the columns are text in Kotlin, so the compiler can't check them, and the app tests use
 * prepared answers. A wrong name only showed on a phone, where the page didn't open.
 * What it reads: the Kotlin files of apps/kotlin/shared and src/lib/database.types.ts.
 */
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import type ts from 'typescript';
import { describe, expect, it } from 'vitest';
import { databaseTypesFile, readDatabaseSections } from './app-database';

/** Where the apps read tables. */
const kotlinFolders = ['data', 'ui'].map((part) => `apps/kotlin/shared/${part}/src/commonMain`);

/** One read in the code: the table and the columns as PostgREST writes them. */
type TableRead = { table: string; columns: string };

/** The text a Kotlin expression stands for: texts joined by +, names of constants and $names. */
function textOf(expression: string, constants: Map<string, string>): string {
  const parts = expression.match(/"[^"]*"|[A-Za-z_]+/g) ?? [];
  return parts
    .map((part) => {
      if (!part.startsWith('"')) return constants.get(part) ?? `unknown constant ${part}`;
      return part.slice(1, -1).replace(/\$(\w+)/g, (_, name: string) => constants.get(name) ?? '');
    })
    .join('');
}

/** The text constants of one Kotlin file, in order, because a later one can hold an earlier one. */
function constantsIn(code: string): Map<string, string> {
  const constants = new Map<string, string>();
  for (const [, name, value] of code.matchAll(
    /const val (\w+)(?:: String)? =\s*((?:"[^"]*"|\w+)(?:\s*\+\s*(?:"[^"]*"|\w+))*)/g,
  ))
    constants.set(name ?? '', textOf(value ?? '', constants));
  return constants;
}

/**
 * Every rows() and rowsWhere() call of one Kotlin file: its first two arguments, with the constants
 * filled in. The file's own constants win over the ones from [elsewhere].
 */
function readsIn(code: string, elsewhere = new Map<string, string>()): TableRead[] {
  const constants = new Map([...elsewhere, ...constantsIn(code)]);
  return [
    ...code.matchAll(/tables\s*\.(?:rows|rowsWhere)\(\s*("[^"]*"|\w+),\s*("[^"]*"|\w+)/g),
  ].map(([, table, columns]) => ({
    table: textOf(table ?? '', constants),
    columns: textOf(columns ?? '', constants),
  }));
}

/** Splits `a,b(c,d)` at the commas that are not inside brackets. */
function topLevelParts(columns: string): string[] {
  const parts = [''];
  let depth = 0;
  for (const letter of columns) {
    if (letter === '(') depth += 1;
    if (letter === ')') depth -= 1;
    if (letter === ',' && depth === 0) parts.push('');
    else parts[parts.length - 1] += letter;
  }
  return parts.map((part) => part.trim());
}

/** The names in [columns] that the database doesn't have, such as "chapters.published_at". */
function unknownNames(
  tables: Map<string, ts.TypeLiteralNode>,
  table: string,
  columns: string,
): string[] {
  const row = tables.get(table);
  if (!row) return [table];
  const known = new Set(row.members.map((member) => member.name?.getText()));
  return topLevelParts(columns).flatMap((part) => {
    // A joined table: its name, perhaps "!inner", and its own columns in brackets.
    const joined = /^(\w+)(?:!\w+)?\((.*)\)$/.exec(part);
    if (joined) return unknownNames(tables, joined[1] ?? '', joined[2] ?? '');
    return known.has(part) ? [] : [`${table}.${part}`];
  });
}

describe('table reads of the apps', () => {
  const { tables } = readDatabaseSections(readFileSync(databaseTypesFile, 'utf8'));
  const files = kotlinFolders.flatMap((folder) =>
    readdirSync(folder, { recursive: true, encoding: 'utf8' })
      .filter((file) => file.endsWith('.kt'))
      .map((file) => readFileSync(join(folder, file), 'utf8')),
  );
  const everyConstant = new Map(files.flatMap((code) => [...constantsIn(code)]));
  const reads = files.flatMap((code) => readsIn(code, everyConstant));

  it('asks only for tables and columns the database has', () => {
    // The apps read about thirty lists; far fewer found means this test no longer reads the code.
    expect(reads.length).toBeGreaterThan(20);
    expect(reads.flatMap((read) => unknownNames(tables, read.table, read.columns))).toEqual([]);
  });

  it('finds a wrong column, also inside a joined table', () => {
    const code =
      'private const val INNER = "code,no_such_day"\n' +
      'private const val OUTER =\n    "slug,title," +\n        "chapters!inner($INNER)"\n' +
      'tables.rows("stories", OUTER, Row.serializer())';
    const [read] = readsIn(code);
    expect(unknownNames(tables, read?.table ?? '', read?.columns ?? '')).toEqual([
      'chapters.no_such_day',
    ]);
  });
});
