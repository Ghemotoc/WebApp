/**
 * Guards docs/retention.md, the list of how long each kind of member data is kept (story S1-E13-08).
 *
 * Why: the Privacy notice makes promises from that list, and builders read their limits there. A new
 * table with member data and no row in the list means nobody decided how long it is kept
 * (Definition of Done, Privacy; GDPR art. 5(1)(e), storage limitation).
 * Who runs it: `npm test`, so CI runs it on every pull request.
 * What it reads: supabase/schema.sql, where every table's comment starts with its kind
 * ("kind: user_content" or "kind: user_action" for member data; story S1-E1-02), and docs/retention.md.
 */
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { describe, expect, it } from 'vitest';

/** The comment on a table of member content or member actions; the first group is the table's name. */
const memberTableComment =
  /^COMMENT ON TABLE "public"\."([a-z0-9_]+)" IS 'kind: user_(?:content|action)\b/gm;

/**
 * Lists the tables that hold what members write or do.
 *
 * @param schemaText - the contents of supabase/schema.sql
 * @returns the table names, in the order of the file
 */
function findMemberTables(schemaText: string): string[] {
  return [...schemaText.matchAll(memberTableComment)].flatMap((match) => match[1] ?? []);
}

/**
 * Finds the member tables that no row of the retention schedule names.
 *
 * @param memberTables - the names of the tables to look for
 * @param scheduleText - the contents of docs/retention.md
 * @returns the tables without a row
 */
function findTablesWithoutRow(memberTables: string[], scheduleText: string): string[] {
  // Only the table's rows count: a name in the introduction says nothing about how long data is kept.
  const rows = scheduleText.split('\n').filter((line) => line.startsWith('|'));
  // A row writes a table as `name`, or one of its columns as `name.column`.
  return memberTables.filter(
    (tableName) =>
      !rows.some((row) => row.includes(`\`${tableName}\``) || row.includes(`\`${tableName}.`)),
  );
}

/**
 * Reads a file of the repository.
 *
 * @param path - the path from the repository's root
 * @returns the file's text
 */
function readRepositoryFile(path: string): string {
  return readFileSync(fileURLToPath(new URL(`../${path}`, import.meta.url)), 'utf8');
}

describe('the retention schedule', () => {
  it('has a row for every table of member content or member actions', () => {
    const memberTables = findMemberTables(readRepositoryFile('supabase/schema.sql'));

    // An empty list would mean the comments changed shape and this test checks nothing.
    expect(memberTables.length).toBeGreaterThan(100);
    expect(findTablesWithoutRow(memberTables, readRepositoryFile('docs/retention.md'))).toEqual([]);
  });

  it('names a new member table that has no row', () => {
    const schemaText = `COMMENT ON TABLE "public"."new_letters" IS 'kind: user_content; reportable: story';`;

    expect(
      findTablesWithoutRow(findMemberTables(schemaText), 'new_letters\n| Likes | `story_likes` |'),
    ).toEqual(['new_letters']);
  });

  it('leaves out tables that hold no member data', () => {
    expect(findMemberTables(`COMMENT ON TABLE "public"."moods" IS 'kind: platform';`)).toEqual([]);
  });
});
