/**
 * The function runs in Deno, which opens a file only by its whole name, ".ts" included, also for a type.
 * The website's own build doesn't mind, so a short name in a shared file goes unseen there. This test
 * follows every import from index.ts and looks for the file (S1-E18-61).
 */
import { existsSync, readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { expect, it } from 'vitest';

/** Every import of a file and of the files it reaches whose name is no file. */
function missingFiles(file: string, seen = new Set<string>()): string[] {
  if (seen.has(file)) return [];
  seen.add(file);
  const names = [...readFileSync(file, 'utf8').matchAll(/^(?:import|export)\s[^;'"]*?from\s+'(\.[^']+)'/gm)].map((found) => found[1] ?? '');
  return names.flatMap((name) => {
    const path = join(dirname(file), name);
    if (!/\.(ts|js|json)$/.test(path) || !existsSync(path)) return [`${file}: ${name}`];
    return path.endsWith('.ts') ? missingFiles(path, seen) : [];
  });
}

it('every file that the function needs is named in full', () => {
  expect(missingFiles(join(process.cwd(), 'supabase/functions/link-cards/index.ts'))).toEqual([]);
});
