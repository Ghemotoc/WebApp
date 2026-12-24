/**
 * The calls of the translation box on a case page: the Translate button (story S1-E18-04, part 2) and
 * "I read this in Firefox" (S1-E18-22).
 *
 * Who calls it: hooks/useCaseTranslation.ts.
 * What it calls next: admin_case_translation() (…_s1_e18_04_case_translation.sql) for the state,
 * admin_mark_case_read_in_firefox() (…_s1_e18_22_swedish_norwegian_danish_open.sql), and POST /api/translate-case (server/translate-case.ts) for one translation, which nobody stores.
 */
import type { AppSupabaseClient } from '@/lib/supabase';
import type { Json } from '@/lib/database.types';
import {
  translateCaseAnswerSchema,
  translateCaseErrorSchema,
  type TranslateCaseFailure,
  type TranslatedText,
} from '@/schemas/translateCase';

import { failureFromCode, ModerationError } from './moderationQueue';

/** What the page shows about translating a case, and about a ban that waits for a second yes. */
export interface CaseTranslationState {
  /** The button shows: the switch is on, this moderator may use it and the case has words. */
  isOffered: boolean;
  /** The button "I read this in Firefox" may show: staff read other languages there (S1-E18-22). */
  isFirefoxOffered: boolean;
  /** When a machine last translated the case for a moderator. */
  translatedAt: string | null;
  /** When somebody first chose a ban on this open case; the account is suspended since then. */
  banAskedAt: string | null;
  /** This moderator may close the account now. */
  mayConfirmBan: boolean;
  /** This moderator asked, and another one is there to confirm. */
  needsAnotherModerator: boolean;
}

/** One press of the button: the texts, or why there are none. */
export type TranslationOutcome = { texts: TranslatedText[] } | { failure: TranslateCaseFailure };

/** A time in the answer, or null. */
function timeOf(value: Json | undefined): string | null {
  return typeof value === 'string' ? value : null;
}

/**
 * Reads admin_case_translation()'s JSON.
 *
 * @param data - as the database returns it
 * @returns the state; everything off for an answer it can't read
 */
export function caseTranslationFrom(data: Json): CaseTranslationState {
  const record = data !== null && typeof data === 'object' && !Array.isArray(data) ? data : {};
  return {
    isOffered: record.is_offered === true,
    isFirefoxOffered: record.is_firefox_offered === true,
    translatedAt: timeOf(record.translated_at),
    banAskedAt: timeOf(record.ban_asked_at),
    mayConfirmBan: record.may_confirm_ban === true,
    needsAnotherModerator: record.needs_another_moderator === true,
  };
}

/**
 * Reads the state of a case.
 *
 * @param client - the shared Supabase client
 * @param caseId - the case's ID
 * @returns the state
 * @throws ModerationError when the caller may not see the case or the database can't be reached
 */
export async function fetchCaseTranslation(
  client: AppSupabaseClient,
  caseId: string,
): Promise<CaseTranslationState> {
  const { data, error } = await client.rpc('admin_case_translation', { target_case_id: caseId });
  if (error !== null) throw new ModerationError(failureFromCode(error.code));
  return caseTranslationFrom(data);
}

/**
 * Remembers that this moderator read the case with Firefox's translation, so a ban needs a second yes
 * and the person is told that a machine translated the text (DSA art. 17(3)(c)).
 *
 * @param client - the shared Supabase client
 * @param caseId - the case's ID
 * @throws ModerationError when the case is decided already, or the caller may not decide it
 */
export async function markCaseReadInFirefox(
  client: AppSupabaseClient,
  caseId: string,
): Promise<void> {
  const { error } = await client.rpc('admin_mark_case_read_in_firefox', { target_case_id: caseId });
  if (error !== null) throw new ModerationError(failureFromCode(error.code));
}

/**
 * Has the texts of a case translated into English and Romanian.
 *
 * @param client - the shared Supabase client, for the moderator's own sign-in
 * @param caseId - the case's ID
 * @returns the texts, or why there are none; 'unavailable' when the answer never came
 */
export async function translateCase(
  client: AppSupabaseClient,
  caseId: string,
): Promise<TranslationOutcome> {
  // Step 1: our server asks the database as this moderator, so it gets their own sign-in.
  const { data } = await client.auth.getSession();
  const accessToken = data.session?.access_token;
  if (accessToken === undefined) return { failure: 'signed_out' };
  const response = await fetch('/api/translate-case', {
    method: 'POST',
    headers: { Authorization: `Bearer ${accessToken}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ caseId }),
  }).catch(() => null);
  // Step 2: its answer, or its refusal in one of the words we know.
  const body: unknown = await response?.json().catch(() => null);
  const answer = translateCaseAnswerSchema.safeParse(body);
  if (response?.ok === true && answer.success) return { texts: answer.data.texts };
  const refusal = translateCaseErrorSchema.safeParse(body);
  return { failure: refusal.success ? refusal.data.error : 'unavailable' };
}
