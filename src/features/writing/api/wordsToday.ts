/**
 * The words a writer has written today, for the editor's yellow Today box (board D05, "Today ·
 * 412 · words written"; NEWLOOK-7b).
 *
 * The number is the writer's own row in writing_days for today (GAPS-12f): the net new words a
 * trigger on chapters keeps per Romanian day. Only the writer can read their rows (policy
 * writing_days_select_own), so the box never shows anyone else's count.
 * Who calls it: useWordsToday. What it calls next: the writing_days table.
 */
import type { AppSupabaseClient } from '@/lib/supabase';

/**
 * Today as YYYY-MM-DD in Romanian time, the day writing_days counts in.
 *
 * @param now - the moment to read (now unless a test gives one)
 * @returns the day
 */
export function writingDayToday(now: Date = new Date()): string {
  // "en-CA" writes dates as YYYY-MM-DD.
  return new Intl.DateTimeFormat('en-CA', { timeZone: 'Europe/Bucharest' }).format(now);
}

/**
 * Reads the signed-in writer's words for today.
 *
 * @param client - the shared Supabase client
 * @param day - the day to read, YYYY-MM-DD
 * @returns the words, 0 when nothing was written that day
 * Errors: throws with Supabase's message when the database can't be reached.
 */
export async function fetchWordsToday(client: AppSupabaseClient, day: string): Promise<number> {
  const { data, error } = await client
    .from('writing_days')
    .select('words')
    .eq('day', day)
    .maybeSingle();
  if (error !== null) throw new Error(`Could not read today's words: ${error.message}`);
  return data?.words ?? 0;
}
