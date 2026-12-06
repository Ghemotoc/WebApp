/**
 * readingGoal: the member's private reading goal, "3 of 5 stories this month" (boards A01, C01
 * and C08; engagement idea 4, approved by Robert on 4 Dec 2026: opt-in and private).
 *
 * The goal is how many stories to finish each month (1 to 50) and, if the reader wants, of which
 * story form. A story counts once it reached the Finished shelf this month (Romania time).
 * Who calls it: useReadingGoal (Home's This week card, the Library's Only you see this box and the
 * goal form) and the staff switch on Staff › Hub.
 * What it calls next: my_reading_goal() and save_reading_goal() in …_newlook_reading_goal.sql, and
 * admin_set_writing_feature_shown() for the staff switch. The database reads only the caller's
 * own library; nobody else can read the goal.
 */
import { z } from 'zod';

import type { AppSupabaseClient } from '@/lib/supabase';

/** The story forms a goal can count (the fixed categories, FORMS-1); null counts any story. */
export const readingGoalForms = ['fiction', 'poetry', 'nonfiction_essays', 'plays'] as const;

/** One story form a goal can count. */
export type ReadingGoalForm = (typeof readingGoalForms)[number];

/** The most stories a month a goal may ask for (the database refuses more). */
export const mostStoriesPerMonth = 50;

/** The ring's circumference: a 23 px radius, as board A01 draws it (2 × π × 23). */
export const ringCircumference = 144.5;

/** What my_reading_goal() answers. */
const readingGoalSchema = z.object({
  is_shown: z.boolean(),
  month_start: z.string(),
  goal: z
    .object({
      stories_per_month: z.number().int().min(1).max(mostStoriesPerMonth),
      category_slug: z.enum(readingGoalForms).nullable(),
    })
    .nullable(),
  finished_this_month: z.number().int().nonnegative(),
});

/** The goal a member set. */
export interface ReadingGoalChoice {
  storiesPerMonth: number;
  /** The story form it counts, or null for any story. */
  form: ReadingGoalForm | null;
}

/** The member's reading goal as the pages show it. */
export interface ReadingGoal {
  /** The staff switch (flag reading_goal): off hides the goal everywhere. */
  isShown: boolean;
  /** The goal, or null while the member set none (it is opt-in). */
  goal: ReadingGoalChoice | null;
  /** Stories finished since the month began, of the goal's form when it has one. */
  finishedThisMonth: number;
}

/**
 * Reads the signed-in member's reading goal.
 *
 * @param client - the shared Supabase client
 * @returns the goal and this month's count
 * @throws when the database refuses (nobody signed in) or answers something unexpected
 */
export async function fetchReadingGoal(client: AppSupabaseClient): Promise<ReadingGoal> {
  // Step 1: ask the database; it works out who is asking from the session.
  const { data, error } = await client.rpc('my_reading_goal');
  if (error !== null) throw new Error(`Could not read the reading goal: ${error.message}`);
  // Step 2: check the shape, so a change in the function fails here and not on a page.
  const answer = readingGoalSchema.parse(data);
  return {
    isShown: answer.is_shown,
    goal:
      answer.goal === null
        ? null
        : { storiesPerMonth: answer.goal.stories_per_month, form: answer.goal.category_slug },
    finishedThisMonth: answer.finished_this_month,
  };
}

/**
 * Sets, changes or removes the member's goal.
 *
 * @param client - the shared Supabase client
 * @param choice - the new goal, or null to remove it
 * @throws Error with the database's words when it refuses (a number out of range, a staff account)
 */
export async function saveReadingGoal(
  client: AppSupabaseClient,
  choice: ReadingGoalChoice | null,
): Promise<void> {
  // The database takes null for "no goal" and "any story"; the generated types name only values.
  const { error } = await client.rpc('save_reading_goal', {
    wanted_stories_per_month: (choice?.storiesPerMonth ?? null) as number,
    wanted_category_slug: (choice?.form ?? null) as string,
  });
  if (error !== null) throw new Error(`Could not save the reading goal: ${error.message}`);
}

/**
 * How much of the ring to fill: the finished share of the goal along the circumference, never
 * past a full ring (board A01 draws 3 of 5 as "86.7 144.5").
 *
 * @param finished - the stories finished this month
 * @param goal - the stories the goal asks for
 * @returns the length of the filled arc
 */
export function ringFillLength(finished: number, goal: number): number {
  if (goal <= 0 || finished <= 0) return 0;
  const share = Math.min(1, finished / goal);
  return Math.round(share * ringCircumference * 10) / 10;
}

/**
 * The typed number as a goal, or null while it is empty or outside 1 to 50.
 *
 * @param typed - what the field holds
 * @returns the whole number, or null
 */
export function storiesFromTyped(typed: string): number | null {
  const count = Number(typed.trim());
  if (typed.trim() === '' || !Number.isInteger(count)) return null;
  if (count < 1 || count > mostStoriesPerMonth) return null;
  return count;
}
