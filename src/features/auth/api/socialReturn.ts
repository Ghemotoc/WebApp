/**
 * What happens when Google, Apple or Microsoft send the person back to /auth/social-return
 * (story S1-E2-09).
 *
 * Who calls it: components/SocialReturnPage.tsx, once per visit.
 * What it calls next: Supabase Auth (the session the provider's redirect made) and
 * api/socialSignIn.ts: finishSocialSignUp() with the answers kept by the sign-up form, or
 * cancelSocialSignUp() for a provider account nobody finished.
 * The cases, in order:
 * 1. the provider or Supabase Auth sent an error back: say why (a provider can't join an account
 *    that is already set up unless connected from Settings, criterion 5);
 * 2. connecting from Settings (mode=link): back to Settings › Ways to log in;
 * 3. not signed in: something went wrong on the way; signed in after logging in again to confirm
 *    deleting the account (mode=confirm, S1-E13-03): back to Settings › Delete account with
 *    ?delete=confirm, which opens the dialog again;
 * 3c. a staff account on the staff domain (made now on its first Google sign-in): straight to
 *     the staff address asked for, or /staff, with any kept answers dropped (S1-E2-07c; Robert,
 *     1 Dec 2026; NEWLOOK-14, board S13);
 * 3d. from the staff sign-in page (mode=staff) with an account that isn't staff: nothing is
 *     kept, that session is closed and the page says "That isn't a staff account" (board S13);
 * 4. the sign-up form kept answers: finish the sign-up, or cancel it when a rule refuses;
 * 5. no answers: an ordinary log-in, or someone who never joined, whose account is cancelled.
 */
import type { AppSupabaseClient } from '@/lib/supabase';

import {
  cancelSocialSignUp,
  finishSocialSignUp,
  takeKeptAnswers,
  type SocialSignUpRule,
} from './socialSignIn';
import { signOutHere } from './signIn';
import { finishStaffSignIn, staffSignInPath, takeStaffReturn } from './staffSignIn';

/** What the return page says when it doesn't move on. */
export type SocialReturnMessage =
  'alreadyHasAccount' | 'linkTaken' | 'cancelled' | 'notJoined' | 'failed';

/** What the return page does: go somewhere, or say something. */
export type SocialReturnOutcome =
  | { kind: 'go'; to: string }
  | { kind: 'say'; message: SocialReturnMessage }
  | { kind: 'refused'; rule: SocialSignUpRule };

/** What the address said when the person came back, read before Supabase tidies it. */
export interface SocialReturnAddress {
  /**
   * 'link' when connecting from Settings; 'confirm' when confirming a deletion (S1-E13-03);
   * 'staff' from the staff sign-in page (board S13).
   */
  mode: string | null;
  /** The error code from the provider or Supabase Auth, if any. */
  errorCode: string | null;
  /** Its description, which carries the database's reason when a trigger refused. */
  errorDescription: string | null;
}

/**
 * Reads the mode and any error from the address: Supabase puts errors in the query or after #.
 *
 * @param location - window.location, or a test's stand-in
 * @returns the parts the page needs
 */
export function readSocialReturnAddress(location: {
  search: string;
  hash: string;
}): SocialReturnAddress {
  const query = new URLSearchParams(location.search);
  const fragment = new URLSearchParams(location.hash.replace(/^#/, ''));
  const either = (name: string) => query.get(name) ?? fragment.get(name);
  return {
    mode: query.get('mode'),
    errorCode: either('error_code') ?? either('error'),
    errorDescription: either('error_description'),
  };
}

/**
 * True when Supabase Auth could not save the provider identity: its generic answer when a database
 * trigger (guard_identity_link) refused it.
 *
 * @param address - the parts of the address
 * @returns whether the identity was refused
 */
function isIdentityRefused(address: SocialReturnAddress): boolean {
  const saidCreatingIdentity =
    address.errorDescription?.toLowerCase().includes('error creating identity') === true;
  return address.errorCode === 'unexpected_failure' && saidCreatingIdentity;
}

/**
 * Turns an error from the way back into the message to show (case 1).
 *
 * @param address - the parts of the address
 * @returns the message
 */
export function messageForError(address: SocialReturnAddress): SocialReturnMessage {
  // guard_identity_link() refused: the email has an account set up already.
  if (address.errorDescription?.includes('identity_link_not_requested') === true) {
    return 'alreadyHasAccount';
  }
  // Supabase Auth hides the trigger's text on a log-in (live, 12 Dec 2026): it answers only
  // unexpected_failure with "Error creating identity". The one trigger that refuses a new identity
  // is guard_identity_link(), so this too means the email has an account set up already.
  if (isIdentityRefused(address)) return 'alreadyHasAccount';
  // Connecting a provider account that already belongs to someone else.
  if (address.errorCode === 'identity_already_exists') return 'linkTaken';
  // The person pressed Cancel at the provider.
  if (address.errorCode === 'access_denied') return 'cancelled';
  return 'failed';
}

/**
 * Finishes a sign-up with the kept answers (case 4); a refusal keeps nothing.
 *
 * @param client - the shared Supabase client, signed in
 * @param keptAnswers - from takeKeptAnswers()
 * @returns home, or the rule that refused
 */
async function finishWithAnswers(
  client: AppSupabaseClient,
  keptAnswers: Parameters<typeof finishSocialSignUp>[1],
): Promise<SocialReturnOutcome> {
  const finished = await finishSocialSignUp(client, keptAnswers);
  if (finished.outcome !== 'refused') return { kind: 'go', to: '/' };
  await cancelSocialSignUp(client);
  return { kind: 'refused', rule: finished.rule };
}

/**
 * Refuses an account that came back from the staff sign-in page but isn't staff (case 3d): a
 * provider account made just now is removed, a member's own account is left as it was, this
 * device is signed out, and the staff sign-in page explains (board S13, "Wrong account").
 *
 * @param client - the shared Supabase client, signed in
 * @returns the staff sign-in page with ?account=not-staff
 */
async function refuseOnStaffSignIn(client: AppSupabaseClient): Promise<SocialReturnOutcome> {
  takeKeptAnswers();
  takeStaffReturn();
  await cancelSocialSignUp(client);
  await signOutHere(client);
  return { kind: 'go', to: `${staffSignInPath}?account=not-staff` };
}

/**
 * Decides what the return page does (the cases above).
 *
 * @param client - the shared Supabase client
 * @param address - from readSocialReturnAddress()
 * @returns where to go, or what to say
 * Errors: throws when Supabase or the database can't be reached; the page then says it failed.
 */
export async function settleSocialReturn(
  client: AppSupabaseClient,
  address: SocialReturnAddress,
): Promise<SocialReturnOutcome> {
  // Case 1: an error on the way back. Kept answers are dropped so they are never reused.
  if (address.errorCode !== null || address.errorDescription !== null) {
    takeKeptAnswers();
    return { kind: 'say', message: messageForError(address) };
  }
  // Case 2: a provider connected from Settings.
  if (address.mode === 'link') return { kind: 'go', to: '/settings#ways-to-log-in' };
  // Case 3: no session means the provider's answer never reached Supabase.
  const { data } = await client.auth.getSession();
  if (data.session === null) return { kind: 'say', message: 'failed' };
  // Case 3b: a log-in again to confirm deleting the account: back to that panel (S1-E13-03).
  if (address.mode === 'confirm')
    return { kind: 'go', to: '/settings?delete=confirm#delete-account' };
  // Case 3c: staff go straight to the staff site; they never become members.
  if (await finishStaffSignIn(client)) {
    takeKeptAnswers();
    return { kind: 'go', to: takeStaffReturn() };
  }
  // Case 3d: the staff sign-in page with a member or personal account: refused, nothing created.
  if (address.mode === 'staff') return refuseOnStaffSignIn(client);
  // Case 4: a sign-up started on the form.
  const keptAnswers = takeKeptAnswers();
  if (keptAnswers !== null) return finishWithAnswers(client, keptAnswers);
  // Case 5: a log-in. An account that was never set up is removed, and the person is asked to join.
  const cancelled = await cancelSocialSignUp(client);
  return cancelled === 'already_set_up'
    ? { kind: 'go', to: '/' }
    : { kind: 'say', message: 'notJoined' };
}
