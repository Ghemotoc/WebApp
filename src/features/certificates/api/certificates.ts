/**
 * Writing certificates: the student's own list, the teacher's results list for a class, the
 * public check of a code and the staff revoke (bundle CLASSES, part e; story S1-E8-12). Since
 * CERT-1 every certificate prints the pen name, or the @username without one; no real name is
 * stored (Robert, 11 Dec 2026, 14:11 UTC).
 *
 * Who calls it: hooks/useCertificates.ts and hooks/useClassCertificates.ts. What it calls next:
 * my_certificates(), verify_certificate(), class_certificates(),
 * issue_class_certificates(), admin_certificate() and admin_revoke_certificate() in
 * supabase/migrations/…_classes_e_certificates.sql. The database checks every rule (only the
 * class's teacher signs, only the student reads their own certificates); this file only reads the
 * answers and turns refusals into CertificateError.
 */
import type { Enums, Json } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';

import { pictureFromJson, type StoredPicture } from '@/features/pictures/api/pictures';

import {
  certificateColourOf,
  certificatePatternOf,
  certificateSealOf,
  crestColoursOf,
  type CertificateLook,
} from '../lib/certificateLook';

/**
 * What a certificate says the student did: Contestant, Finalist, Winner or, from a class
 * competition only, Readers' choice (CLASS-POINTS part 3; story S1-E8-17).
 */
export type CertificateResult = Enums<'certificate_result'>;

/** The three results, in the order the teacher's list offers them. */
export const certificateResults: CertificateResult[] = ['participant', 'finalist', 'winner'];

/**
 * Every result a certificate can carry. Readers' choice is never picked by hand: it comes from
 * a competition's confirmed results (Robert, 13 Nov 2026, decision 16).
 */
const everyCertificateResult: CertificateResult[] = [...certificateResults, 'readers_choice'];

/** One of the signed-in student's certificates, as "Certificates" and the sheet draw it. */
export interface MyCertificate {
  id: string;
  code: string;
  programmeName: string;
  result: CertificateResult;
  className: string;
  schoolName: string | null;
  teacherName: string;
  signedAt: string;
  isRevoked: boolean;
  /** The name the sheet prints: the pen name, or the @username without one (CERT-1). */
  penName: string;
  /** Who signs first for the company (the settings table). */
  signatoryName: string;
  /**
   * True for a certificate from a writing contest (S1-E11-15; CONTESTS-13b2c): no class and no
   * teacher.
   */
  isContest: boolean;
  /** The contest's name in both languages, so the sheet prints the one it is in; null for a class. */
  contestName: { ro: string; en: string } | null;
  /** The colour and pattern saved when it was signed (G13a); Plum with none for a contest. */
  look: CertificateLook;
  /** The crest it was signed with (G13b), or null for the cat; its file only once checked. */
  crest: StoredPicture | null;
}

/**
 * What anyone sees when they check a code: what it says, who it was given to (pen name or
 * @username), the class, the school and who signed it (BOOKS-8c, user story 8.17; CERT-1, board
 * G17 V55). Never a real name.
 */
export interface CertificateCheck {
  status: 'valid' | 'revoked' | 'retired' | 'unknown';
  programmeName: string | null;
  result: CertificateResult | null;
  schoolName: string | null;
  signedAt: string | null;
  className: string | null;
  teacherName: string | null;
  /** The pen name or @username it was given to; null for an unknown code. */
  shownName: string | null;
  /** True for a writing contest's certificate: no class and no teacher. */
  isContest: boolean;
  /** When it was withdrawn, for a revoked certificate; null otherwise. */
  revokedAt: string | null;
}

/** Why the database refused a call. */
export type CertificateFailure =
  | 'not_allowed'
  | 'teacher_only'
  | 'not_member'
  | 'result'
  | 'programme'
  | 'empty'
  | 'archived'
  | 'missing'
  | 'revoked'
  | 'reason'
  | 'look'
  | 'crest'
  | 'no_winners'
  | 'readers_choice'
  | 'competition_result'
  | 'unreachable';

/** The error a refused call throws. */
export class CertificateError extends Error {
  constructor(readonly failure: CertificateFailure) {
    super(`The certificate call was refused: ${failure}`);
    this.name = 'CertificateError';
  }
}

/** The database's hints and the failure each one means. */
const failureForHint: Record<string, CertificateFailure> = {
  not_allowed: 'not_allowed',
  'space:not_allowed': 'not_allowed',
  'space:missing': 'missing',
  'space:not_class': 'missing',
  'space:archived': 'archived',
  'certificate:teacher_only': 'teacher_only',
  'certificate:not_member': 'not_member',
  'certificate:result': 'result',
  'certificate:programme': 'programme',
  'certificate:empty': 'empty',
  'certificate:missing': 'missing',
  'certificate:revoked': 'revoked',
  'certificate:reason': 'reason',
  'certificate:look': 'look',
  'certificate:crest': 'crest',
  'certificate:no_winners': 'no_winners',
  'certificate:readers_choice': 'readers_choice',
  'certificate:competition_result': 'competition_result',
};

/**
 * Turns a database error into a CertificateError.
 *
 * @param error - Postgres's hint and code
 * @returns the failure by hint; a refusal without a hint is not_allowed, anything else unreachable
 */
export function certificateErrorFrom(error: {
  hint?: string | null;
  code?: string;
}): CertificateError {
  const byHint = failureForHint[error.hint ?? ''];
  if (byHint !== undefined) return new CertificateError(byHint);
  if (error.code === '42501') return new CertificateError('not_allowed');
  return new CertificateError('unreachable');
}

/**
 * An object from the answer, or an empty one when it is anything else.
 *
 * @param value - one value of the answer
 * @returns the object
 */
export function objectOf(value: Json | undefined): Record<string, Json | undefined> {
  return value !== null && typeof value === 'object' && !Array.isArray(value) ? value : {};
}

/**
 * A text value, or null when the database sent anything else.
 *
 * @param value - one field of the answer
 * @returns the text, or null
 */
export function textOrNull(value: Json | undefined): string | null {
  return typeof value === 'string' ? value : null;
}

/**
 * A result from the answer, or null when it isn't one a certificate can carry.
 *
 * @param value - one field of the answer
 * @returns the result, or null
 */
export function resultOrNull(value: Json | undefined): CertificateResult | null {
  const found = everyCertificateResult.find((result) => result === value);
  return found ?? null;
}

/**
 * Reads a contest's name in both languages from my_certificates() (CONTESTS-13b2c).
 *
 * @param value - the contest_name field
 * @returns both names, or null for a class certificate
 */
function contestNameFrom(value: Json | undefined): { ro: string; en: string } | null {
  const names = objectOf(value);
  const romanian = textOrNull(names['ro']);
  const english = textOrNull(names['en']);
  if (romanian === null || english === null) return null;
  return { ro: romanian, en: english };
}

/**
 * Reads a certificate's look from a row (G13a); anything unknown keeps the default.
 *
 * @param row - one row of my_certificates() or class_certificates()
 * @returns the colour and pattern
 */
export function lookFrom(row: Record<string, Json | undefined>): CertificateLook {
  return {
    colour: certificateColourOf(row['look_colour']),
    pattern: certificatePatternOf(row['look_pattern']),
    seal: certificateSealOf(row['look_seal']),
    crestColours: crestColoursOf(row['look_crest_colours']),
  };
}

/**
 * Reads one certificate from my_certificates().
 *
 * @param value - one element of the answer
 * @returns the certificate
 */
export function myCertificateFrom(value: Json): MyCertificate {
  const row = objectOf(value);
  return {
    id: String(row['id']),
    code: String(row['code']),
    programmeName: String(row['programme_name']),
    result: resultOrNull(row['result']) ?? 'participant',
    className: String(row['class_name'] ?? ''),
    schoolName: textOrNull(row['school_name']),
    teacherName: String(row['teacher_name'] ?? ''),
    signedAt: String(row['signed_at']),
    isRevoked: row['is_revoked'] === true,
    penName: String(row['pen_name'] ?? ''),
    signatoryName: String(row['signatory_name'] ?? ''),
    isContest: row['is_contest'] === true,
    contestName: contestNameFrom(row['contest_name']),
    look: lookFrom(row),
    crest: pictureFromJson(row['crest'] ?? null),
  };
}

/**
 * The signed-in student's certificates, newest first.
 *
 * @param client - the Supabase client
 * @returns the certificates
 * @throws CertificateError when signed out (not_allowed) or unreachable
 */
export async function listMyCertificates(client: AppSupabaseClient): Promise<MyCertificate[]> {
  const { data, error } = await client.rpc('my_certificates');
  if (error) throw certificateErrorFrom(error);
  return Array.isArray(data) ? data.map(myCertificateFrom) : [];
}

/**
 * Reads the answer of verify_certificate().
 *
 * @param value - the answer
 * @returns the check
 */
export function certificateCheckFrom(value: Json): CertificateCheck {
  const row = objectOf(value);
  const status = row['status'];
  const isKnown = status === 'valid' || status === 'revoked' || status === 'retired';
  return {
    status: isKnown ? status : 'unknown',
    programmeName: textOrNull(row['programme_name']),
    result: resultOrNull(row['result']),
    schoolName: textOrNull(row['school_name']),
    signedAt: textOrNull(row['signed_at']),
    className: textOrNull(row['class_name']),
    teacherName: textOrNull(row['teacher_name']),
    shownName: textOrNull(row['shown_name']),
    isContest: row['is_contest'] === true,
    revokedAt: textOrNull(row['revoked_at']),
  };
}

/**
 * Checks a certificate's code. Anyone may, signed in or not.
 *
 * @param client - the Supabase client
 * @param code - the code as typed
 * @returns the check
 * @throws CertificateError when unreachable
 */
export async function verifyCertificate(
  client: AppSupabaseClient,
  code: string,
): Promise<CertificateCheck> {
  const { data, error } = await client.rpc('verify_certificate', { code });
  if (error) throw certificateErrorFrom(error);
  return certificateCheckFrom(data);
}
