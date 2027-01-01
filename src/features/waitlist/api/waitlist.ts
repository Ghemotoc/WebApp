/**
 * The waiting list's calls for the person waiting: their own place and their answer (bundle
 * WAITLIST-1, story S1-E2-24).
 *
 * Who calls it: hooks/useMyWaitlist.ts; staffWaitlist.ts beside it holds the staff half and shares
 * the reasons a call can fail.
 * What it calls next: my_waitlist() and set_my_waitlist_interest() (…_waitlist1_02_waitlist.sql).
 * The database checks who may ask; this file checks the answer's shape, so a changed answer fails
 * loudly instead of drawing nonsense.
 */
import type { Enums } from '@/lib/database.types';
import { hasFields, isOneOf, isText, isTextOrNull } from '@/lib/plainChecks';
import type { AppSupabaseClient } from '@/lib/supabase';

/** What a person comes for: write, read or both (the database's waitlist_interest). */
export type WaitlistInterest = Enums<'waitlist_interest'>;

/**
 * Why a call didn't work, in words the page can explain. market_closed and under_market_age come
 * from letting people in (MARKETS-2b, S1-E11-32): someone's country isn't open yet, or they are
 * under its minimum age at the moment they would be let in.
 */
export type WaitlistFailure =
  'not_allowed' | 'refused' | 'market_closed' | 'under_market_age' | 'unreachable';

/** The error a refused call throws. */
export class WaitlistError extends Error {
  constructor(public readonly failure: WaitlistFailure) {
    super(`Waiting list call failed: ${failure}`);
  }
}

/** The refusals the database names in its hint when letting people in (MARKETS-2b). */
const namedRefusals: readonly WaitlistFailure[] = ['market_closed', 'under_market_age'];

/**
 * Turns a database error into a reason.
 *
 * @param error - Postgres's error code and hint
 * @returns not_allowed (42501); for a refusal (23514), the named refusal in the hint or refused;
 *   otherwise unreachable
 */
export function failureFromError(error: { code?: string; hint?: string }): WaitlistFailure {
  if (error.code === '42501') return 'not_allowed';
  if (error.code !== '23514') return 'unreachable';
  const named = namedRefusals.find((refusal) => refusal === error.hint);
  return named ?? 'refused';
}

/** The caller's place: not on the list, or on it (waiting or let in). */
export type MyWaitlist =
  | { on_list: false }
  | {
      on_list: true;
      waiting: boolean;
      interest: WaitlistInterest;
      joined_at: string;
      admitted_at: string | null;
      // The person's country and whether it is open yet (MARKETS-2b): the holding page says when
      // they wait for their country rather than for a place.
      country: string | null;
      market_open: boolean;
    };

const interests: readonly WaitlistInterest[] = ['write', 'read', 'both'];

/**
 * Reads my_waitlist()'s answer. Every page asks it, so this check stays free of zod
 * (src/lib/plainChecks.ts says why).
 *
 * @param answer - what the database answered
 * @returns the place, or null for an unknown shape
 */
function readMyWaitlist(answer: unknown): MyWaitlist | null {
  if (!hasFields(answer)) return null;
  if (answer.on_list === false) return { on_list: false };
  const { on_list, waiting, interest, joined_at, admitted_at, country, market_open } = answer;
  const hasTexts = isText(joined_at) && isTextOrNull(admitted_at) && isTextOrNull(country);
  if (on_list !== true || !hasTexts || !isOneOf(interests, interest)) return null;
  if (typeof waiting !== 'boolean' || typeof market_open !== 'boolean') return null;
  return { on_list, waiting, interest, joined_at, admitted_at, country, market_open };
}

/**
 * Reads the caller's place on the list.
 *
 * @param client - the shared Supabase client
 * @returns the place
 * Errors: throws WaitlistError when the call fails or the answer has an unknown shape.
 */
export async function fetchMyWaitlist(client: AppSupabaseClient): Promise<MyWaitlist> {
  const { data, error } = await client.rpc('my_waitlist');
  if (error !== null) throw new WaitlistError(failureFromError(error));
  const place = readMyWaitlist(data);
  if (place === null) throw new WaitlistError('unreachable');
  return place;
}

/**
 * Changes the caller's "write, read or both" answer while they wait.
 *
 * @param client - the shared Supabase client
 * @param wanted - the new answer
 * Errors: throws WaitlistError ('refused' when the caller isn't waiting any more).
 */
export async function saveMyWaitlistInterest(
  client: AppSupabaseClient,
  wanted: WaitlistInterest,
): Promise<void> {
  const { error } = await client.rpc('set_my_waitlist_interest', { wanted });
  if (error !== null) throw new WaitlistError(failureFromError(error));
}
