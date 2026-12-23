/**
 * Member details in the admin site: read a member's username, pen name, bio, avatar, country and
 * language, and change one of them with a reason (bundle ADMIN-EDIT; Robert, 28 Nov 2026: "Yes,
 * admins can edit member details", each change with a reason, a staff log entry and a notice to
 * the member). DOB-1 adds the date of birth, through admin_set_birth_date(); since S1-E2-28 staff
 * correct the year too, and a date that makes the member older needs a document first
 * (admin_ask_birth_date_proof(), …_s1_e2_28_correct_a_wrong_date_of_birth.sql).
 *
 * Who calls it: hooks/useMemberDetails.ts. What it calls next: admin_member_details() and
 * admin_set_member_detail() (migration 20270205100833_adminedit1_02_member_details.sql). Both
 * check the caller's role and staff session themselves; the change also writes the audit log,
 * the change record and the member's notice in the same transaction. This file only passes the
 * answers on.
 */
import type { AppSupabaseClient } from '@/lib/supabase';

/** The details staff may change, in the order the panel lists them. */
export const memberDetailNames = [
  'handle',
  'pen_name',
  'bio',
  'avatar',
  'country',
  'locale',
  // DOB-1 and S1-E2-28: the date of birth, year included. The panel never shows the saved date: staff see the age group only (architecture 1.8.3).
  'birth_date',
] as const;

/** One detail staff may change. */
export type MemberDetailName = (typeof memberDetailNames)[number];

/** Why a read or a change failed, in words the panel can explain (the database's hints). */
export const memberDetailFailures = [
  'not_allowed',
  'own_account',
  // S1-E2-25: only the owner acts on a staff account.
  'staff_account',
  'reason_missing',
  'no_such_account',
  'unchanged',
  'taken',
  'too_short',
  'too_long',
  'spaces',
  'invisible_characters',
  'unknown_country',
  'under_country_age',
  'unknown_language',
  'not_a_past_day',
  // S1-E2-28: an earlier date needs a document first; one request at a time.
  'proof_needed',
  'already_asked',
  'proof_not_needed',
  'refused',
  'unreachable',
] as const;
export type MemberDetailFailure = (typeof memberDetailFailures)[number];

/** The error a refused call throws. */
export class MemberDetailError extends Error {
  constructor(public readonly failure: MemberDetailFailure) {
    super(`Member detail call failed: ${failure}`);
  }
}

/**
 * Turns a database error into a reason.
 *
 * @param refusal - Postgres's error code and hint
 * @returns the hint when the panel knows it; a word rule's hint (reserved, swearword and the
 *   like) becomes refused; otherwise not_allowed (42501), refused (23514 or 22023) or unreachable
 */
export function memberDetailFailureOf(refusal: {
  code?: string;
  hint?: string;
}): MemberDetailFailure {
  const knownHint = memberDetailFailures.find((failure) => failure === refusal.hint);
  if (knownHint !== undefined) return knownHint;
  if (refusal.code === '42501') return 'not_allowed';
  if (refusal.code === '23514' || refusal.code === '22023') return 'refused';
  return 'unreachable';
}

/** A member's details as the panel shows them. Never the year of birth. */
export interface MemberDetails {
  handle: string | null;
  penName: string | null;
  bio: string;
  countryCode: string | null;
  /** The province or state with its own age rule: '' for none, 'ZZ' for not known (REGION-1). */
  legalRegionCode: string;
  locale: string;
  /** Whether the member has a picture or a drawn avatar (false: the initials show). */
  hasOwnAvatar: boolean;
}

/**
 * Reads one member's details.
 *
 * @param client - the shared Supabase client
 * @param userId - the account
 * @returns the details
 * Errors: throws MemberDetailError (not_allowed for the content editor and members;
 *   no_such_account for a deleted account).
 */
export async function fetchMemberDetails(
  client: AppSupabaseClient,
  userId: string,
): Promise<MemberDetails> {
  const { data, error } = await client.rpc('admin_member_details', { target_user_id: userId });
  if (error !== null) throw new MemberDetailError(memberDetailFailureOf(error));
  // The function always answers one row for a live account, or raises.
  const row = data[0];
  if (row === undefined) throw new MemberDetailError('no_such_account');
  return {
    handle: row.handle,
    penName: row.pen_name,
    bio: row.bio,
    countryCode: row.country_code,
    legalRegionCode: row.legal_region_code,
    locale: row.locale,
    hasOwnAvatar: row.has_own_avatar,
  };
}

/**
 * One change, as the panel asks for it. The avatar takes no value: it goes back to the initials. The
 * country may carry its province or state ("CA-QC", lib/memberPlace.ts; REGION-1).
 */
export interface MemberDetailChange {
  detail: MemberDetailName;
  value: string;
  reason: string;
}

/**
 * Changes one detail.
 *
 * @param client - the shared Supabase client
 * @param userId - the account
 * @param change - which detail, its new value and the reason
 * @returns the value the database saved (cleaned as the member's own forms clean it), or null
 * Errors: throws MemberDetailError with the database's reason.
 */
export async function changeMemberDetail(
  client: AppSupabaseClient,
  userId: string,
  change: MemberDetailChange,
): Promise<string | null> {
  // The date of birth has its own function, which knows when a document is needed (S1-E2-28).
  if (change.detail === 'birth_date') {
    const { data, error } = await client.rpc('admin_set_birth_date', {
      target_user_id: userId,
      new_birth_date: change.value,
      reason_given: change.reason,
    });
    if (error !== null) throw new MemberDetailError(memberDetailFailureOf(error));
    return data;
  }
  const { data, error } = await client.rpc('admin_set_member_detail', {
    target_user_id: userId,
    detail_name: change.detail,
    new_value: change.value,
    reason_given: change.reason,
  });
  if (error !== null) throw new MemberDetailError(memberDetailFailureOf(error));
  return data;
}

/**
 * Asks a member for one document, so a wrong date of birth can be corrected (S1-E2-28).
 *
 * @param client - the shared Supabase client
 * @param userId - the account
 * @param reason - why, for the audit log
 * Errors: throws MemberDetailError (already_asked while the member can already send one).
 */
export async function askBirthDateProof(
  client: AppSupabaseClient,
  userId: string,
  reason: string,
): Promise<void> {
  const { error } = await client.rpc('admin_ask_birth_date_proof', {
    target_user_id: userId,
    reason_given: reason,
  });
  if (error !== null) throw new MemberDetailError(memberDetailFailureOf(error));
}
