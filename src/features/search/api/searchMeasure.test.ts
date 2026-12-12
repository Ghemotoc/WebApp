/**
 * Tests for counting a finished search (SEARCH-2e): the three sizes and what count_search()
 * receives. Never the words.
 */
import { describe, expect, it, vi } from 'vitest';

import type { AppSupabaseClient } from '@/lib/supabase';

import { countSearch, resultSizeOf } from './searchMeasure';

describe('resultSizeOf', () => {
  it('calls a search that found nothing none', () => {
    expect(resultSizeOf(0)).toBe('none');
  });

  it('calls 1 to 5 stories few and 6 or more many', () => {
    expect(resultSizeOf(1)).toBe('few');
    expect(resultSizeOf(5)).toBe('few');
    expect(resultSizeOf(6)).toBe('many');
  });
});

describe('countSearch', () => {
  it('sends the size and the two facts, and nothing else', async () => {
    const rpc = vi.fn().mockResolvedValue({ data: null, error: null });
    const client = { rpc } as unknown as AppSupabaseClient;
    await countSearch(client, { resultSize: 'few', usedCorrection: true, usedFilters: false });
    expect(rpc).toHaveBeenCalledWith('count_search', {
      result_size: 'few',
      used_correction: true,
      used_filters: false,
    });
  });

  it('says so when the database refuses', async () => {
    const rpc = vi.fn().mockResolvedValue({ data: null, error: { message: 'no' } });
    const client = { rpc } as unknown as AppSupabaseClient;
    await expect(
      countSearch(client, { resultSize: 'none', usedCorrection: false, usedFilters: false }),
    ).rejects.toThrow('Could not count the search');
  });
});
