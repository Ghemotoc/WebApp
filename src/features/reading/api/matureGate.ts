/**
 * The mature-content gate's answer and the one call it makes (story MATURE-1, boards B23 and
 * B23b; Robert approved them on 16 Dec 2026, 18:15 to 18:16 UTC).
 *
 * get_story_page() and get_chapter() send `mature_gate`: null when nothing is asked, 'answer' for
 * the question (B23), 'age_check' for a member who must pass the Didit check first where the law
 * asks for it (B23b), or 'log_in' for a visitor there (they log in or join first). While it isn't
 * null, get_chapter() sends no text.
 * Who calls it: storyPage.ts and chapter.ts (matureGateOf) and MatureGate (confirmMatureContent).
 * What it calls next: the confirm_mature_content() database function.
 */
import type { AppSupabaseClient } from '@/lib/supabase';

/** What the gate asks first; null when the work opens straight away. */
export type MatureGateAsk = 'answer' | 'age_check' | 'log_in' | null;

/**
 * Reads the gate from an answer, whatever was stored (older cached answers carry none).
 *
 * @param value - the `mature_gate` field as the database sent it
 * @returns one of the three asks, or null
 */
export function matureGateOf(value: unknown): MatureGateAsk {
  if (value === 'answer' || value === 'age_check' || value === 'log_in') return value;
  return null;
}

/**
 * The signed-in adult answers "I'm 18 or over, open it", once for the account.
 *
 * @param client - the shared Supabase client
 * @returns nothing once saved
 * Errors: throws with Supabase's message when signed out, under 18, where the age check comes
 *   first (the database refuses each), or when the database can't be reached.
 */
export async function confirmMatureContent(client: AppSupabaseClient): Promise<void> {
  const { error } = await client.rpc('confirm_mature_content');
  if (error !== null) throw new Error(`Could not save the answer: ${error.message}`);
}
