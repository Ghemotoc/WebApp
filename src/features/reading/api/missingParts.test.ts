/**
 * Tests for reading the parts a collection misses (boards B21 and B22, S1-E1-29).
 * Who runs it: `npm test`. Supabase is a small fake here.
 */
import { describe, expect, it, vi } from 'vitest';

import type { AppSupabaseClient } from '@/lib/supabase';

import { fetchMissingParts } from './missingParts';

/** Reads the parts from a database that answers with the given data. */
function partsFrom(data: unknown) {
  const rpc = vi.fn().mockResolvedValue({ data, error: null });
  return fetchMissingParts({ rpc } as unknown as AppSupabaseClient, 'tales');
}

describe('fetchMissingParts', () => {
  it('reads the parts in the work’s order', async () => {
    const answer = [
      { after_position: 0, title: 'The preface' },
      { after_position: 4, title: 'The fifth tale' },
    ];
    await expect(partsFrom(answer)).resolves.toEqual([
      { afterPosition: 0, title: 'The preface' },
      { afterPosition: 4, title: 'The fifth tale' },
    ]);
  });

  it('reads a complete work as no missing parts', async () => {
    await expect(partsFrom([])).resolves.toEqual([]);
  });

  it.each([
    [null],
    [{}],
    [[null]],
    [[{ after_position: -1, title: 'A tale' }]],
    [[{ after_position: 1.5, title: 'A tale' }]],
    [[{ after_position: '1', title: 'A tale' }]],
    [[{ after_position: 1, title: null }]],
  ])('refuses an answer of an unknown shape: %j', async (answer) => {
    await expect(partsFrom(answer)).rejects.toThrow('unexpected shape');
  });
});
