/**
 * Tests for how the writing calls read the 18+ age rule (ADULT-18a): the database refuses with a
 * hint, and each call answers 'adult_needs_18', so the screens can say why.
 */
import { describe, expect, it, vi } from 'vitest';

import type { AppSupabaseClient } from '@/lib/supabase';

import { setChapterRating } from './chapters';
import { setMyStoryVisibility } from './stories';

/** A client whose rpc() gives this answer. */
function clientAnswering(answer: { data: unknown; error: unknown }): AppSupabaseClient {
  return { rpc: vi.fn().mockResolvedValue(answer) } as unknown as AppSupabaseClient;
}

const refusal = { message: 'This rating needs an older writer.', hint: 'rating_too_high_for_age' };

describe('the 18+ age rule in the writing calls', () => {
  it('opening an 18+ story to more readers under 18 answers adult_needs_18', async () => {
    const client = clientAnswering({ data: null, error: refusal });
    await expect(setMyStoryVisibility(client, 'a-story', 'public')).resolves.toBe('adult_needs_18');
  });

  it('any other error is still thrown', async () => {
    const client = clientAnswering({ data: null, error: { message: 'no connection', hint: null } });
    await expect(setMyStoryVisibility(client, 'a-story', 'public')).rejects.toThrow(
      'no connection',
    );
  });

  it('a chapter rating above the writer’s age answers too_high_for_age', async () => {
    const client = clientAnswering({ data: 'too_high_for_age', error: null });
    await expect(setChapterRating(client, 'abc', '18_plus')).resolves.toBe('too_high_for_age');
  });
});
