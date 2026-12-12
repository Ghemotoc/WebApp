/**
 * The Finish account page's reads and writes (DOB-1b, board H17): what is still owed, saving the
 * date of birth once, and sending the confirmation email again.
 *
 * Who calls it: hooks/useMyFinishAccount.ts.
 * What it calls: my_finish_account() and set_my_birth_date() (supabase/migrations/
 * 20270205101017_dob1_birth_date.sql) and Supabase Auth's resend for the sign-up email. Nothing
 * here logs the address or the date (CLAUDE.md rule 12).
 */
import type { Json } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';

/** What the page still asks of the signed-in member. */
export interface FinishAccount {
  /** True while the date-of-birth rules are on and the profile has no date yet. */
  needsBirthDate: boolean;
  /** True while the email isn't confirmed. */
  needsEmail: boolean;
  /** The member's own address, for "Link sent to …". */
  email: string;
  /** When the last confirmation email went, as an ISO time, or null. */
  emailSentAt: string | null;
}

/** Why the date could not be saved: the hint set_my_birth_date() raises, or 'other'. */
export type BirthDateSaveProblem = 'already_set' | 'not_a_past_day' | 'birth_year_fixed' | 'other';

/** A refusal from set_my_birth_date(), carrying which rule refused it. */
export class BirthDateSaveError extends Error {
  constructor(readonly problem: BirthDateSaveProblem) {
    super(`The date of birth was not saved: ${problem}`);
    this.name = 'BirthDateSaveError';
  }
}

/**
 * The cache key for one member's answer, so a log-out never shows the last person's.
 *
 * @param userId - the signed-in member, or null
 * @returns the key
 */
export function finishAccountQueryKey(userId: string | null) {
  return ['finish-account', userId] as const;
}

/**
 * Reads my_finish_account()'s JSON into the page's shape.
 *
 * @param answer - the function's answer (null when signed out)
 * @returns what is owed, or null when signed out
 */
export function readFinishAccount(answer: Json | null): FinishAccount | null {
  if (answer === null || typeof answer !== 'object' || Array.isArray(answer)) return null;
  const sentAt = answer.email_sent_at;
  return {
    needsBirthDate: answer.needs_birth_date === true,
    needsEmail: answer.needs_email === true,
    email: typeof answer.email === 'string' ? answer.email : '',
    emailSentAt: typeof sentAt === 'string' ? sentAt : null,
  };
}

/**
 * Asks the database what the member still owes.
 *
 * @param client - the shared Supabase client
 * @returns what is owed, or null when signed out
 * @throws Error when the database can't be reached
 */
export async function fetchMyFinishAccount(
  client: AppSupabaseClient,
): Promise<FinishAccount | null> {
  const { data, error } = await client.rpc('my_finish_account');
  if (error !== null)
    throw new Error(`Could not read what the account still needs: ${error.message}`);
  return readFinishAccount(data);
}

/**
 * Saves the member's own date of birth (once; staff correct it later).
 *
 * @param client - the shared Supabase client
 * @param isoDate - the date as YYYY-MM-DD
 * @returns the account's state afterwards (account_status as text)
 * @throws BirthDateSaveError naming the rule that refused it
 */
export async function saveMyBirthDate(client: AppSupabaseClient, isoDate: string): Promise<string> {
  const { data, error } = await client.rpc('set_my_birth_date', { new_birth_date: isoDate });
  if (error === null) return data;
  const known: readonly BirthDateSaveProblem[] = [
    'already_set',
    'not_a_past_day',
    'birth_year_fixed',
  ];
  const hint = known.find((problem) => problem === error.hint);
  throw new BirthDateSaveError(hint ?? 'other');
}

/**
 * Sends the confirmation email again.
 *
 * @param client - the shared Supabase client
 * @param email - the member's own address
 * @throws Error when Supabase refuses, for example when asked again too soon
 */
export async function resendConfirmationEmail(
  client: AppSupabaseClient,
  email: string,
): Promise<void> {
  const { error } = await client.auth.resend({ type: 'signup', email });
  if (error !== null)
    throw new Error(`Could not send the email again: ${error.code ?? error.message}`);
}
