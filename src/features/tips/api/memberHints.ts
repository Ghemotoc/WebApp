/**
 * memberHints: the signed-in member's tips for new members (board A16; doc "Content: tips for new
 * members", approved by Robert on 5 Dec 2026): the Home box and the seven one-time hints.
 *
 * Who calls it: hooks/useMemberHints.ts (every tip and hint) and closeHintQuietly.ts (the pages
 * whose own action stops a hint, such as following a genre).
 * What it calls next: my_member_hints(), note_member_hint_shown() and close_member_hint() in
 * …_newlook_a16_member_hints.sql. The database keeps a key and dates only, never what the member
 * read; nobody else can read the rows.
 */
import { hasFields, isOneOf, isText, isTextOrNull } from '@/lib/plainChecks';
import type { AppSupabaseClient } from '@/lib/supabase';

/** The Home box and the seven hints of the brief (H1 to H7), as the database names them. */
export const hintKeys = [
  'home_tips',
  'read_genres',
  'story_comments',
  'story_stats',
  'editor_drafts',
  'comment_box',
  'profile_safety',
  'write_guides',
] as const;

/** One tip's key. */
export type HintKey = (typeof hintKeys)[number];

/** The seven hints in place (every key but the Home box). */
export type InPlaceHintKey = Exclude<HintKey, 'home_tips'>;

/** One tip's state as the member's pages use it. */
export interface HintState {
  /** How many days it showed without an answer (at most 3). */
  timesShown: number;
  /** The last day (YYYY-MM-DD, Romania time) it showed, or null when never. */
  lastShownOn: string | null;
  /** True once Got it, Hide these tips or the thing it explains closed it for good. */
  isClosed: boolean;
}

/** Everything the tips need to decide whether to show. */
export interface MemberHints {
  /** The staff switch (flag member_tips). */
  isShown: boolean;
  /** Staff accounts never see tips (they are view-only on the main site). */
  isStaff: boolean;
  /** The day the account was made (YYYY-MM-DD, Romania time), or null when unknown. */
  joinedOn: string | null;
  /** Today (YYYY-MM-DD, Romania time), the database's day, so the rules agree with it. */
  today: string;
  /** The tips the member has met; a tip not listed was never shown. */
  hints: Partial<Record<HintKey, HintState>>;
}

/** The most days a hint shows without an answer (the database counts no further). */
const mostDaysShown = 3;

/**
 * Says whether a value is how many days a hint showed: a whole number from 0 to 3.
 *
 * @param value - the answer's times_shown
 * @returns true when it fits
 */
function isDaysShown(value: unknown): value is number {
  return Number.isInteger(value) && Number(value) >= 0 && Number(value) <= mostDaysShown;
}

/**
 * Reads one tip of the answer. Read and other first pages ask for the tips, so the check stays
 * free of zod (src/lib/plainChecks.ts says why, S1-E1-29).
 *
 * @param item - one item of the answer's "hints"
 * @returns the tip's key and its state
 * @throws Error when it has an unexpected shape
 */
function hintFrom(item: unknown): [HintKey, HintState] {
  if (hasFields(item) && isOneOf(hintKeys, item.key)) {
    const { key, times_shown: timesShown, last_shown_on: lastShownOn, is_closed: isClosed } = item;
    if (isDaysShown(timesShown) && isTextOrNull(lastShownOn) && typeof isClosed === 'boolean') {
      return [key, { timesShown, lastShownOn, isClosed }];
    }
  }
  throw new Error('A tip has an unexpected shape.');
}

/**
 * Reads my_member_hints()'s answer, so a change in the function fails here and not on a page.
 *
 * @param answer - what the database answered
 * @returns the switch, the days and each tip's state
 * @throws Error when it has an unexpected shape
 */
function memberHintsFrom(answer: unknown): MemberHints {
  if (hasFields(answer) && Array.isArray(answer.hints)) {
    const { is_shown: isShown, is_staff: isStaff, joined_on: joinedOn, today } = answer;
    const hasSwitches = typeof isShown === 'boolean' && typeof isStaff === 'boolean';
    if (hasSwitches && isTextOrNull(joinedOn) && isText(today)) {
      const hints = Object.fromEntries(answer.hints.map(hintFrom));
      return { isShown, isStaff, joinedOn, today, hints };
    }
  }
  throw new Error('The tips have an unexpected shape.');
}

/**
 * Reads the signed-in member's tips.
 *
 * @param client - the shared Supabase client
 * @returns the switch, the days and each tip's state
 * @throws when the database refuses (nobody signed in) or answers something unexpected
 */
export async function fetchMemberHints(client: AppSupabaseClient): Promise<MemberHints> {
  // Step 1: ask the database; it works out who is asking from the session.
  const { data, error } = await client.rpc('my_member_hints');
  if (error !== null) throw new Error(`Could not read the tips: ${error.message}`);
  // Step 2: check the shape and name the parts as the pages use them.
  return memberHintsFrom(data);
}

/**
 * Counts today as one of a hint's (at most three) days; the database counts a day once.
 *
 * @param client - the shared Supabase client
 * @param key - which hint showed
 * @throws Error with the database's words when it refuses
 */
export async function noteHintShown(client: AppSupabaseClient, key: HintKey): Promise<void> {
  const { error } = await client.rpc('note_member_hint_shown', { wanted_key: key });
  if (error !== null) throw new Error(`Could not note the tip: ${error.message}`);
}

/**
 * Closes a tip for good: Got it, Hide these tips, or the member used what it explains.
 *
 * @param client - the shared Supabase client
 * @param key - which tip
 * @throws Error with the database's words when it refuses
 */
export async function closeHint(client: AppSupabaseClient, key: HintKey): Promise<void> {
  const { error } = await client.rpc('close_member_hint', { wanted_key: key });
  if (error !== null) throw new Error(`Could not close the tip: ${error.message}`);
}
