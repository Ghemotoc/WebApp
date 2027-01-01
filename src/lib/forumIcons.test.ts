/**
 * Story S1-E20-28: the icons the website offers are exactly the names the database allows, so a
 * chosen icon is never refused and a stored one is never unknown.
 */
import { readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';

import { describe, expect, it } from 'vitest';

import { forumIconNames } from './forumIcons';

const migrations = join(process.cwd(), 'supabase/migrations');

/** The names inside is_forum_icon() in the migration that created it. */
function namesInTheDatabase(): string[] {
  const file = readdirSync(migrations).find((name) => name.endsWith('_s1_e20_28_forum_icons.sql'));
  const sql = readFileSync(join(migrations, file ?? 'missing'), 'utf8');
  const start = sql.indexOf('function public.is_forum_icon');
  const body = sql.slice(start, sql.indexOf('$$;', start));
  return [...body.matchAll(/'([a-z0-9-]+)'/g)].map((match) => match[1] ?? '');
}

describe('forum icons', () => {
  it('offers exactly the names the database allows', () => {
    expect([...forumIconNames].sort()).toEqual(namesInTheDatabase().sort());
  });

  it('offers each name once, and all 62', () => {
    expect(new Set(forumIconNames).size).toBe(62);
  });
});

describe('the drawings', () => {
  it('has a drawing for every icon that can be chosen (npm run icons:draw)', () => {
    const files = readdirSync(join(process.cwd(), 'src/components/icons/phosphor/forum'));
    expect(files.map((file) => file.replace(/\.ts$/, '')).sort()).toEqual(
      [...forumIconNames].sort(),
    );
  });
});
