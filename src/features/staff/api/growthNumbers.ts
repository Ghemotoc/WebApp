/**
 * Reads the growth graphs' numbers for the staff Metrics page (bundle GROWTH-STATS-1; Robert,
 * 22 Dec 2026, 20:59 UTC).
 *
 * Who calls it: hooks/useGrowthNumbers.ts.
 * What it calls next: admin_growth_numbers() (…_growth1_growth_graphs.sql), which answers only the
 * owner and admins in a staff session. Totals only: nothing here is about one person.
 */
import type { Json } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';

import {
  listOf,
  type MarketWriters,
  MarchNumbersError,
  numberOrNull,
  objectOf,
} from './marchNumbers';

/** The time ranges offered, in days; null is everything since the first member or work. */
export const growthRanges = [null, 365, 90, 30] as const;
export type GrowthRange = (typeof growthRanges)[number];

/** What one point of a graph stands for. */
export type GrowthStep = 'day' | 'week' | 'month';

/** One day, week or month. */
export interface GrowthPoint {
  /** Its first day, "YYYY-MM-DD", by the Romanian date. */
  startsOn: string;
  /** Totals by its end, and how many were new in it. */
  members: number;
  newMembers: number;
  works: number;
  newWorks: number;
  classics: number;
  newClassics: number;
  /** Chapter reads in it; null when the nightly count holds nothing for it. */
  reads: number | null;
  /** Different members active that day, or in the 7 or 30 days before its last count; or null. */
  active: number | null;
  /** Different members who published a chapter in it. */
  writers: number;
}

/** What the graphs show. */
export interface GrowthNumbers {
  step: GrowthStep;
  /** Oldest first; the last one is still running. */
  points: GrowthPoint[];
  membersByCountry: MarketWriters[];
}

/**
 * One point in the page's words.
 *
 * @param row - one item of the answer's points
 * @returns the point
 */
function pointFromRow(row: Record<string, Json | undefined>): GrowthPoint {
  // Every total is always sent; 0 is only the safe reading of a broken answer.
  const total = (value: Json | undefined) => numberOrNull(value) ?? 0;
  return {
    startsOn: typeof row.starts_on === 'string' ? row.starts_on : '',
    members: total(row.members),
    newMembers: total(row.new_members),
    works: total(row.works),
    newWorks: total(row.new_works),
    classics: total(row.classics),
    newClassics: total(row.new_classics),
    reads: numberOrNull(row.reads),
    active: numberOrNull(row.active),
    writers: total(row.writers),
  };
}

/**
 * The answer in the page's words.
 *
 * @param answer - what admin_growth_numbers() returned
 * @returns the numbers
 */
export function growthNumbersFromAnswer(answer: Json): GrowthNumbers {
  const fields = objectOf(answer);
  const step = fields.step === 'day' || fields.step === 'week' ? fields.step : 'month';
  return {
    step,
    points: listOf(fields.points).map(pointFromRow),
    membersByCountry: listOf(fields.members_by_country).map((row) => ({
      market: typeof row.market === 'string' ? row.market : 'other',
      count: numberOrNull(row.count) ?? 0,
    })),
  };
}

/**
 * Reads the numbers for one time range.
 *
 * @param client - the shared Supabase client
 * @param range - the range in days, or null for everything
 * @returns the numbers
 * Errors: throws MarchNumbersError('not_allowed') for anyone but the owner and admins (42501),
 *   'unreachable' for anything else.
 */
export async function fetchGrowthNumbers(
  client: AppSupabaseClient,
  range: GrowthRange,
): Promise<GrowthNumbers> {
  // Leaving the range out asks for everything (the function's default).
  const { data, error } = await client.rpc(
    'admin_growth_numbers',
    range === null ? {} : { range_days: range },
  );
  if (error !== null) {
    throw new MarchNumbersError(error.code === '42501' ? 'not_allowed' : 'unreachable');
  }
  return growthNumbersFromAnswer(data);
}
