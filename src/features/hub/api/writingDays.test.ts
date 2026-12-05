/**
 * Tests for api/writingDays.ts: the milestones the Writers' hub lists, the month's share and
 * days left, and how each day of the week strip is drawn (NEWLOOK-3c; boards A01 and A03).
 */
import { describe, expect, it } from 'vitest';

import {
  daysUntilMonthCloses,
  fetchWritingDays,
  milestonesToShow,
  monthPercent,
  writingDayState,
  type Milestone,
} from './writingDays';

import type { AppSupabaseClient } from '@/lib/supabase';

/** A client whose rpc() answers with the given data. */
function clientAnswering(data: unknown): AppSupabaseClient {
  return { rpc: async () => ({ data, error: null }) } as unknown as AppSupabaseClient;
}

/** What my_writing_days() sends for a writer with a target of 4 and one milestone reached. */
const answer = {
  today: '2026-11-20',
  is_week_shown: true,
  are_milestones_shown: true,
  days_per_week: 4,
  month_goal: 15000,
  can_show_streak: true,
  shows_streak: false,
  week: [
    { day: '2026-11-16', wrote: true },
    { day: '2026-11-17', wrote: false },
    { day: '2026-11-18', wrote: true },
    { day: '2026-11-19', wrote: true },
    { day: '2026-11-20', wrote: false },
    { day: '2026-11-21', wrote: false },
    { day: '2026-11-22', wrote: false },
  ],
  streak: null,
  month: { start: '2026-11-01', last_day: '2026-11-30', words: 6240, goal: 15000 },
  milestones: [
    { key: 'first_5000', words: 5000, reached_on: '2026-11-09' },
    { key: 'notes_10', words: null, reached_on: null },
    { key: 'contest_entry', words: null, reached_on: null },
    { key: 'goal', words: 15000, reached_on: null },
  ],
};

describe('fetchWritingDays', () => {
  it('reads the database answer into the names the pages use', async () => {
    const days = await fetchWritingDays(clientAnswering(answer));
    expect(days.daysPerWeek).toBe(4);
    expect(days.month).toEqual({
      start: '2026-11-01',
      lastDay: '2026-11-30',
      words: 6240,
      goal: 15000,
    });
    expect(days.milestones?.[0]).toEqual({
      key: 'first_5000',
      words: 5000,
      reachedOn: '2026-11-09',
    });
  });

  it('refuses an answer with a week that is not seven days long', async () => {
    await expect(fetchWritingDays(clientAnswering({ ...answer, week: [] }))).rejects.toThrow();
  });
});

describe('milestonesToShow', () => {
  const mark = (key: Milestone['key'], reachedOn: string | null): Milestone => ({
    key,
    words: null,
    reachedOn,
  });

  it('lists the reached milestones oldest first, then only the next one', () => {
    const rows = milestonesToShow([
      mark('first_5000', '2026-11-09'),
      mark('notes_10', null),
      mark('contest_entry', '2026-11-03'),
      mark('goal', null),
    ]);
    expect(rows.map((row) => row.key)).toEqual(['contest_entry', 'first_5000', 'notes_10']);
  });

  it('shows only the reached ones once every milestone is reached', () => {
    const rows = milestonesToShow([mark('first_5000', '2026-11-02'), mark('goal', '2026-11-20')]);
    expect(rows).toHaveLength(2);
  });
});

describe('monthPercent and daysUntilMonthCloses', () => {
  it('rounds the share down, so 42% shows for 6,240 of 15,000', () => {
    expect(monthPercent(6240, 15000)).toBe(41);
    expect(monthPercent(6300, 15000)).toBe(42);
    expect(monthPercent(20000, 15000)).toBe(100);
  });

  it('counts 10 days from the 20th to the 30th and 0 on the last day', () => {
    expect(daysUntilMonthCloses('2026-11-20', '2026-11-30')).toBe(10);
    expect(daysUntilMonthCloses('2026-11-30', '2026-11-30')).toBe(0);
  });
});

describe('writingDayState', () => {
  const today = '2026-11-20';

  it('fills a day with words and rings today', () => {
    expect(writingDayState({ day: '2026-11-18', wrote: true }, today, null)).toBe('wrote');
    expect(writingDayState({ day: today, wrote: false }, today, null)).toBe('today');
  });

  it('leaves a missed day plain without a streak: a missed day costs nothing', () => {
    expect(writingDayState({ day: '2026-11-17', wrote: false }, today, null)).toBe('plain');
  });

  it('draws a missed day as rest only while a streak is running', () => {
    const running = { days: 5, isRunning: true };
    expect(writingDayState({ day: '2026-11-17', wrote: false }, today, running)).toBe('rest');
    expect(writingDayState({ day: '2026-11-21', wrote: false }, today, running)).toBe('plain');
    const ended = { days: 5, isRunning: false };
    expect(writingDayState({ day: '2026-11-17', wrote: false }, today, ended)).toBe('plain');
  });
});
