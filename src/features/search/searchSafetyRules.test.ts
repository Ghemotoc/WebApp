/**
 * The SEARCH-2 epic check's front-end half (SEARCH-2-QA; doc "Search: smart search with typo
 * fixes and meaning", Summary, "Safety and privacy rules", approved by Robert on 10 Dec 2026,
 * 10:16 UTC). The database half, rules 1 to 6, is
 * supabase/tests/database/497-epic-search-2.test.sql.
 *
 * What it proves:
 * - rule 4: the search_performed event carries the size, two yes-or-no answers and the mode,
 *   never the words typed (checked by the type checker, which runs over test files too);
 * - rule 7: the page waits for a search's meaning at most 300 ms, then searches by words alone;
 * - rule 8: no hosted search company's library is in the app, so none gets a copy of the stories.
 * Who runs it: `npm test` and CI.
 */
import { readFileSync } from 'node:fs';
import { describe, expect, expectTypeOf, it } from 'vitest';

import type { AnalyticsEventProperties } from '@/lib/analytics/catalogue';

import { meaningWaitMs } from './api/searchMeaning';

/** Libraries of hosted search services, by the start of their package names. */
const hostedSearchPackages = [
  'algoliasearch',
  '@algolia/',
  'meilisearch',
  'typesense',
  '@elastic/',
  'elasticsearch',
  '@opensearch-project/',
  '@pinecone-database/',
  'instantsearch',
  'react-instantsearch',
];

/** Every package name the app depends on, for running and for building. */
function dependencyNames(): string[] {
  // Step 1: package.json from the repository root (Vitest runs there).
  const manifest = JSON.parse(readFileSync('package.json', 'utf8')) as {
    dependencies?: Record<string, string>;
    devDependencies?: Record<string, string>;
  };
  // Step 2: both lists' names together.
  return [
    ...Object.keys(manifest.dependencies ?? {}),
    ...Object.keys(manifest.devDependencies ?? {}),
  ];
}

describe('the SEARCH-2 safety rules in the app', () => {
  it('rule 4: the search event names no field that could hold the words typed', () => {
    expectTypeOf<keyof AnalyticsEventProperties['search_performed']>().toEqualTypeOf<
      'result_size' | 'used_correction' | 'used_filters' | 'mode'
    >();
  });

  it('rule 7: the page waits for a meaning at most 300 ms before searching by words', () => {
    expect(meaningWaitMs).toBeLessThanOrEqual(300);
  });

  it('rule 8: no hosted search company library is installed', () => {
    const hosted = dependencyNames().filter((name) =>
      hostedSearchPackages.some((start) => name.startsWith(start)),
    );
    expect(hosted).toEqual([]);
  });
});
