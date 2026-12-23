/**
 * classic-finder: guards how the classics loaders find a work that is already on the platform.
 *
 * What it checks: the texts, tags and Story Atlas loaders share one search, pg_temp.find_classic(),
 * which tells works apart by title, author, language and translator (Robert, 19 Dec 2026: the French
 * Hamlet had replaced the text of the English one), and no two works in the packs would be taken for
 * the same one. How the search behaves in a database is proved by find-classic.check.sql.
 * Who runs it: Vitest (npm test, the "scripts" project). What it reads: the files named below.
 */
import { readFileSync } from 'node:fs';
import { join } from 'node:path';

import { describe, expect, it } from 'vitest';

/** Reads one loader (Vitest runs from the repository root). */
function readLoader(name: string): string {
  return readFileSync(join(process.cwd(), 'scripts/classics', name), 'utf8');
}

/** The shared search as one loader holds it, from its first line to its last. */
function finderIn(name: string): string {
  const match = /create or replace function pg_temp\.find_classic[\s\S]*?\$finder\$;/.exec(
    readLoader(name),
  );
  return match?.[0] ?? '';
}

const loaders = ['load-classic.sql', 'tag-classic.sql', 'load-classic-atlas.sql'];

describe('how a classic is found again', () => {
  it('compares title, author, language and translator', () => {
    const finder = finderIn('load-classic.sql');
    expect(finder).toContain("classic_authors.name in (work ->> 'author', work ->> 'was_author')");
    expect(finder).toContain('stories.title = any (titles)');
    expect(finder).toContain("stories.language_code = work ->> 'language'");
    expect(finder).toContain(
      "classic_works.translator_name in (work ->> 'translator_name', work ->> 'was_translator_name')",
    );
  });

  // LABELS-1 (Robert, 23 Dec 2026): a corrected label finds the book under its old title first, and
  // a story with no translator saved is only the work when its source is the work's own.
  it('looks under the title before a label fix, and tells translations apart by source', () => {
    const finder = finderIn('load-classic.sql');
    expect(finder).toContain("btrim(work ->> 'was_title')");
    expect(finder).toContain(
      "classic_works.translator_name is null and classic_works.source_url = work ->> 'source_url'",
    );
    expect(finder).not.toContain('or classic_works.translator_name is null\n');
  });

  it('gives the tags and atlas loaders the translator and the old title', () => {
    for (const builder of ['build-tags-sql.py', 'build-atlas-sql.py']) {
      for (const key of [
        'translator_name',
        'was_translator_name',
        'source_url',
        'was_title',
        'was_author',
      ]) {
        expect(readLoader(builder)).toContain(`"${key}"`);
      }
    }
  });

  it.each(loaders)('is the same search in %s, and that loader uses it', (name) => {
    expect(finderIn(name)).toBe(finderIn('load-classic.sql'));
    expect(readLoader(name)).toMatch(/pg_temp\.find_classic\((work|atlas), array\[/);
  });

  it('gets the language from every builder', () => {
    expect(readLoader('build-atlas-sql.py')).toContain('atlas["language"] = work["language"]');
    expect(readLoader('build-tags-sql.py')).toContain('"language": work["language"]');
  });
});
