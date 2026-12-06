/**
 * Tests for api/readingGoal.ts: how the database's answer becomes the page's goal, how much of the
 * ring fills, which typed numbers make a goal and what the save sends (NEWLOOK reading goal;
 * boards A01, C01 and C08).
 */
import { describe, expect, it } from 'vitest';

import {
  fetchReadingGoal,
  ringCircumference,
  ringFillLength,
  saveReadingGoal,
  storiesFromTyped,
} from './readingGoal';

import type { AppSupabaseClient } from '@/lib/supabase';

/** A client whose rpc() answers with the given data and remembers what it was asked. */
function clientAnswering(data: unknown) {
  const calls: { name: string; args: unknown }[] = [];
  const client = {
    rpc: async (name: string, args?: unknown) => {
      calls.push({ name, args });
      return { data, error: null };
    },
  } as unknown as AppSupabaseClient;
  return { client, calls };
}

describe('fetchReadingGoal', () => {
  it('reads a goal of 5 poetry stories with 3 finished this month', async () => {
    const { client } = clientAnswering({
      is_shown: true,
      month_start: '2026-12-01',
      goal: { stories_per_month: 5, category_slug: 'poetry' },
      finished_this_month: 3,
    });
    expect(await fetchReadingGoal(client)).toEqual({
      isShown: true,
      goal: { storiesPerMonth: 5, form: 'poetry' },
      finishedThisMonth: 3,
    });
  });

  it('reads no goal when the member set none, because the goal is opt-in', async () => {
    const { client } = clientAnswering({
      is_shown: true,
      month_start: '2026-12-01',
      goal: null,
      finished_this_month: 2,
    });
    expect((await fetchReadingGoal(client)).goal).toBeNull();
  });

  it('refuses an answer of an unexpected shape', async () => {
    const { client } = clientAnswering({ is_shown: true });
    await expect(fetchReadingGoal(client)).rejects.toThrow();
  });
});

describe('saveReadingGoal', () => {
  it('sends the number and the form', async () => {
    const { client, calls } = clientAnswering(null);
    await saveReadingGoal(client, { storiesPerMonth: 4, form: null });
    expect(calls).toEqual([
      {
        name: 'save_reading_goal',
        args: { wanted_stories_per_month: 4, wanted_category_slug: null },
      },
    ]);
  });

  it('sends no number to remove the goal', async () => {
    const { client, calls } = clientAnswering(null);
    await saveReadingGoal(client, null);
    expect(calls[0]?.args).toEqual({ wanted_stories_per_month: null, wanted_category_slug: null });
  });
});

describe('ringFillLength', () => {
  it('fills 3 of 5 as the board draws it', () => {
    expect(ringFillLength(3, 5)).toBe(86.7);
  });

  it('never fills past a full ring when more were finished than the goal asks', () => {
    expect(ringFillLength(8, 5)).toBe(ringCircumference);
  });

  it('draws an empty ring with nothing finished', () => {
    expect(ringFillLength(0, 5)).toBe(0);
  });
});

describe('storiesFromTyped', () => {
  it('takes a whole number from 1 to 50', () => {
    expect(storiesFromTyped(' 12 ')).toBe(12);
    expect(storiesFromTyped('50')).toBe(50);
  });

  it('refuses an empty field, 0, more than 50 and a part of a story', () => {
    expect(storiesFromTyped('')).toBeNull();
    expect(storiesFromTyped('0')).toBeNull();
    expect(storiesFromTyped('51')).toBeNull();
    expect(storiesFromTyped('2.5')).toBeNull();
  });
});
