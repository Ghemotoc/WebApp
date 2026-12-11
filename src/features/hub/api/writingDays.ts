/**
 * writingDays: the member's writing days, writing month, streak and milestones (NEWLOOK-3c;
 * boards A01 "This week", A03 "Writing days" and "Milestones this month", J34 Settings; handover
 * Features tab, 6 and 7).
 *
 * The week is Monday to Sunday against the member's own target, a missed day costs nothing; from
 * 18 an optional streak with two rest days a week that never drops back to zero; milestones are
 * text marks with the day each came, never badges.
 * Who calls it: useWritingDays (the hub box, the milestones, Home's This week and Settings),
 * useSaveWritingHabit (Settings) and the staff switches on Staff › Hub.
 * What it calls next: my_writing_days(), save_writing_habit() and
 * admin_set_writing_feature_shown() in …_newlook_writing_days.sql. The database reads only the
 * caller's own activity; nobody else can read any of it.
 */
import { z } from 'zod';

import type { AppSupabaseClient } from '@/lib/supabase';

import { hubStaffErrorFrom } from './hubStaffErrors';

/** The month goals a writer can pick (board A10: "Pick 5,000, 15,000 or 50,000 words"). */
export const monthGoalChoices = [5000, 15000, 50000] as const;

/** The milestones in the order the database sends them. */
export const milestoneKeys = ['first_5000', 'notes_10', 'contest_entry', 'goal'] as const;

/** One milestone's key. */
export type MilestoneKey = (typeof milestoneKeys)[number];

/** The staff switches (feature flags) on Staff › Hub › Writing days; reading_goal is the Library's. */
export type WritingFeature = 'writing_days' | 'writing_milestones' | 'reading_goal' | 'member_tips';

/** What my_writing_days() answers. */
const writingDaysSchema = z.object({
  today: z.string(),
  is_week_shown: z.boolean(),
  are_milestones_shown: z.boolean(),
  days_per_week: z.number().int().min(1).max(7).nullable(),
  month_goal: z.number().int().positive(),
  can_show_streak: z.boolean(),
  shows_streak: z.boolean(),
  week: z.array(z.object({ day: z.string(), wrote: z.boolean() })).length(7),
  streak: z.object({ days: z.number().int().nonnegative(), is_running: z.boolean() }).nullable(),
  month: z.object({
    start: z.string(),
    last_day: z.string(),
    words: z.number().int().nonnegative(),
    goal: z.number().int().positive(),
  }),
  milestones: z
    .array(
      z.object({
        key: z.enum(milestoneKeys),
        words: z.number().int().positive().nullable(),
        reached_on: z.string().nullable(),
      }),
    )
    .nullable(),
});

/** One day of the week strip. */
export interface WritingDay {
  /** The day, YYYY-MM-DD in Romania time. */
  day: string;
  /** True when the member wrote new words that day. */
  wrote: boolean;
}

/** One milestone of the month. */
export interface Milestone {
  key: MilestoneKey;
  /** The words it stands for (5,000 or the goal), or null for the others. */
  words: number | null;
  /** The day it was reached (YYYY-MM-DD), or null while it is still ahead. */
  reachedOn: string | null;
}

/** The member's writing days as the pages show them. */
export interface WritingDays {
  today: string;
  /** Staff switches: the week (and the month under it) and the milestones. */
  isWeekShown: boolean;
  areMilestonesShown: boolean;
  /** The weekly target, 1 to 7, or null when the member set none. */
  daysPerWeek: number | null;
  monthGoal: number;
  /** True from 18: only then does Settings offer the streak. */
  canShowStreak: boolean;
  showsStreak: boolean;
  /** Monday to Sunday. */
  week: WritingDay[];
  /** The streak while the member asked for it (18 and over), else null. */
  streak: { days: number; isRunning: boolean } | null;
  month: { start: string; lastDay: string; words: number; goal: number };
  /** The month's milestones, or null while staff switched them off. */
  milestones: Milestone[] | null;
}

/** What Settings saves. */
export interface WritingHabitChange {
  daysPerWeek: number | null;
  monthGoal: number;
  showsStreak: boolean;
}

/**
 * Reads the signed-in member's writing days.
 *
 * @param client - the shared Supabase client
 * @returns the week, the month, the streak and the milestones
 * @throws when the database refuses (nobody signed in) or answers something unexpected
 */
export async function fetchWritingDays(client: AppSupabaseClient): Promise<WritingDays> {
  // Step 1: ask the database; it works out who is asking from the session.
  const { data, error } = await client.rpc('my_writing_days');
  if (error !== null) throw new Error(`Could not read the writing days: ${error.message}`);
  // Step 2: check the shape, so a change in the function fails here and not on a page.
  const days = writingDaysSchema.parse(data);
  return {
    today: days.today,
    isWeekShown: days.is_week_shown,
    areMilestonesShown: days.are_milestones_shown,
    daysPerWeek: days.days_per_week,
    monthGoal: days.month_goal,
    canShowStreak: days.can_show_streak,
    showsStreak: days.shows_streak,
    week: days.week,
    streak:
      days.streak === null ? null : { days: days.streak.days, isRunning: days.streak.is_running },
    month: {
      start: days.month.start,
      lastDay: days.month.last_day,
      words: days.month.words,
      goal: days.month.goal,
    },
    milestones:
      days.milestones === null
        ? null
        : days.milestones.map((mark) => ({
            key: mark.key,
            words: mark.words,
            reachedOn: mark.reached_on,
          })),
  };
}

/**
 * Keeps the member's target, month goal and streak choice.
 *
 * @param client - the shared Supabase client
 * @param change - the three choices
 * @throws Error with the database's words when it refuses (a streak under 18, a value out of range)
 */
export async function saveWritingHabit(
  client: AppSupabaseClient,
  change: WritingHabitChange,
): Promise<void> {
  // The database takes null for "no target"; the generated type names it a number only.
  const { error } = await client.rpc('save_writing_habit', {
    wanted_days_per_week: change.daysPerWeek as number,
    wanted_month_goal: change.monthGoal,
    wanted_shows_streak: change.showsStreak,
  });
  if (error !== null) throw new Error(`Could not save the writing days: ${error.message}`);
}

/**
 * Staff: switches the week, the milestones or the reading goal on or off.
 *
 * @param client - the shared Supabase client
 * @param feature - which switch
 * @param turnOn - on or off
 * @throws HubStaffError naming the refusal
 */
export async function setWritingFeatureShown(
  client: AppSupabaseClient,
  feature: WritingFeature,
  turnOn: boolean,
): Promise<void> {
  const { error } = await client.rpc('admin_set_writing_feature_shown', {
    feature_key: feature,
    turn_on: turnOn,
  });
  if (error !== null) throw hubStaffErrorFrom(error);
}

/**
 * The milestones as board A03 lists them: the ones reached, oldest first, then the first one
 * still ahead as "next". The rest wait their turn, so the list never shows a row of "not yet".
 *
 * @param milestones - the month's milestones in the database's order
 * @returns the rows to draw
 */
export function milestonesToShow(milestones: Milestone[]): Milestone[] {
  const reached = milestones
    .filter((mark) => mark.reachedOn !== null)
    .sort((first, second) => (first.reachedOn ?? '').localeCompare(second.reachedOn ?? ''));
  const next = milestones.find((mark) => mark.reachedOn === null);
  return next === undefined ? reached : [...reached, next];
}

/**
 * The share of the month's goal written so far, as a whole percent from 0 to 100.
 *
 * @param words - the month's words
 * @param goal - the month's goal
 * @returns 0 to 100, rounded down so the bar never shows the goal before it is reached
 */
export function monthPercent(words: number, goal: number): number {
  if (goal <= 0) return 0;
  return Math.min(100, Math.max(0, Math.floor((words / goal) * 100)));
}

/**
 * The whole days from today to the month's last day (board A03: "closes in 10 days").
 *
 * @param today - today, YYYY-MM-DD in Romania time, as the database sends it
 * @param lastDay - the month's last day, YYYY-MM-DD
 * @returns 0 on the last day itself, never below 0
 */
export function daysUntilMonthCloses(today: string, lastDay: string): number {
  // Both dates at midnight UTC, so the difference is a whole number of days.
  const dayLength = 24 * 60 * 60 * 1000;
  const difference = Date.parse(`${lastDay}T00:00:00Z`) - Date.parse(`${today}T00:00:00Z`);
  return Math.max(0, Math.round(difference / dayLength));
}

/** How one day of the strip is drawn. */
export type WritingDayState = 'wrote' | 'today' | 'rest' | 'plain';

/**
 * How one day of the week strip looks. A day with new words is filled (today too); today without
 * words yet is ringed; a missed day before today is a rest day only while the member keeps a
 * running streak (from 18, two rest days a week, board Main feature list); every other day is
 * plain, because a missed day costs nothing.
 *
 * @param day - the day
 * @param today - today, YYYY-MM-DD
 * @param streak - the member's streak, or null when they keep none
 * @returns the state
 */
export function writingDayState(
  day: WritingDay,
  today: string,
  streak: WritingDays['streak'],
): WritingDayState {
  if (day.wrote) return 'wrote';
  if (day.day === today) return 'today';
  const isPast = day.day < today;
  if (isPast && streak !== null && streak.isRunning) return 'rest';
  return 'plain';
}

/** Where "Change target" goes: the Writing days section of Settings › Reading (board J34). */
export const writingDaysSettingsPath = '/settings#writing-days';
