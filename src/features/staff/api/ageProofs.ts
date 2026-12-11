/**
 * Proof of age for staff (DIDIT-1b; board S12): what a manual age check holds, a short view of one
 * file, and deleting the files before a decision.
 *
 * Who calls it: hooks/useManualCheckProof.ts and api/manualAgeChecks.ts (decideManualAgeCheck
 * deletes the files first).
 * What it calls next: admin_manual_age_check() for the proof, admin_open_age_proof() for a file's
 * name (each call is a sensitive read in the audit log), then Storage: a signed address that works
 * for 60 seconds, or remove(). The database lets only staff with the Users area (owner, admin,
 * moderators) read or delete the age-proofs bucket, and refuses a decision while a file is still
 * there (20270205101041_didit1b_proof_of_age.sql). Never the user ID, an email or a file name on
 * screen.
 */
import type { AppSupabaseClient } from '@/lib/supabase';

/** The private bucket the files sit in. */
const bucket = 'age-proofs';

/** How long a view address works: long enough to open it, too short to pass around. */
const viewSeconds = 60;

/** One file a manual age check holds. */
export interface AgeProofFile {
  fileId: string;
  /** own_document (the member's), guardian_id or birth_certificate (from a parent or guardian). */
  role: 'own_document' | 'guardian_id' | 'birth_certificate';
  /** For the member's own document: passport, id_card, driving_licence, birth_certificate or school_card. */
  documentKind: string | null;
}

/** A manual age check's proof, as staff see it (board S12). */
export interface ManualCheckProof {
  /** own (the member's document) or guardian (a parent's or guardian's ID and the certificate). */
  route: 'own' | 'guardian' | null;
  sentAt: string | null;
  deletedAt: string | null;
  /** The parent or guardian ticked that they are the member's parent or guardian. */
  isGuardianConfirmed: boolean;
  deleteBy: string | null;
  files: AgeProofFile[];
}

/** The proof part of admin_manual_age_check(). */
interface ProofRow {
  route?: string | null;
  sent_at?: string | null;
  deleted_at?: string | null;
  guardian_confirmed?: boolean;
  delete_by?: string | null;
  files?: { file_id: string; role: AgeProofFile['role']; document_kind: string | null }[];
}

/** The error a refused call throws: not_allowed for the role, unreachable otherwise. */
export class AgeProofStaffError extends Error {
  constructor(public readonly failure: 'not_allowed' | 'unreachable') {
    super(`Proof of age call failed: ${failure}`);
  }
}

/**
 * The failure for a database error code.
 *
 * @returns not_allowed for 42501, unreachable otherwise
 */
function failureFromCode(code: string | undefined): 'not_allowed' | 'unreachable' {
  return code === '42501' ? 'not_allowed' : 'unreachable';
}

/**
 * The route in the app's words.
 *
 * @returns own, guardian or null
 */
function routeOf(value: string | null | undefined): ManualCheckProof['route'] {
  if (value === 'own' || value === 'guardian') return value;
  return null;
}

/**
 * Reads the proof of one manual age check.
 *
 * @param client - the shared Supabase client
 * @param requestId - the manual age check
 * @returns the proof, with an empty file list once the files are gone
 * Errors: throws AgeProofStaffError.
 */
export async function fetchManualCheckProof(
  client: AppSupabaseClient,
  requestId: string,
): Promise<ManualCheckProof> {
  const { data, error } = await client.rpc('admin_manual_age_check', { request_id: requestId });
  if (error !== null) throw new AgeProofStaffError(failureFromCode(error.code));
  const proof = ((data as { proof?: ProofRow } | null)?.proof ?? {}) satisfies ProofRow;
  return {
    route: routeOf(proof.route),
    sentAt: proof.sent_at ?? null,
    deletedAt: proof.deleted_at ?? null,
    isGuardianConfirmed: proof.guardian_confirmed === true,
    deleteBy: proof.delete_by ?? null,
    files: (proof.files ?? []).map((file) => ({
      fileId: file.file_id,
      role: file.role,
      documentKind: file.document_kind,
    })),
  };
}

/**
 * A file's name in the bucket; the database logs the opening.
 *
 * @returns the name
 * Errors: throws AgeProofStaffError.
 */
async function fileNameOf(client: AppSupabaseClient, fileId: string): Promise<string> {
  const { data, error } = await client.rpc('admin_open_age_proof', { file_id: fileId });
  if (error !== null) throw new AgeProofStaffError(failureFromCode(error.code));
  return data;
}

/**
 * A short address to view one file at full size (board S12: "Open full size (logged)").
 *
 * @param client - the shared Supabase client
 * @param fileId - the file
 * @returns an address that works for 60 seconds
 * Errors: throws AgeProofStaffError.
 */
export async function openAgeProofFile(client: AppSupabaseClient, fileId: string): Promise<string> {
  const name = await fileNameOf(client, fileId);
  const { data, error } = await client.storage.from(bucket).createSignedUrl(name, viewSeconds);
  if (error !== null) throw new AgeProofStaffError('unreachable');
  return data.signedUrl;
}

/**
 * Deletes every file a manual age check holds, so the decision can be saved (board S12:
 * "Deciding deletes the file"; Robert, 11 Dec 2026: kept only until staff decide).
 *
 * @param client - the shared Supabase client
 * @param requestId - the manual age check
 * Errors: throws AgeProofStaffError; the decision is then refused, and the files stay for a retry.
 */
export async function deleteManualCheckProof(
  client: AppSupabaseClient,
  requestId: string,
): Promise<void> {
  const proof = await fetchManualCheckProof(client, requestId);
  if (proof.files.length === 0) return;
  // One name at a time: each read is logged, as the database asks of every opening.
  const names: string[] = [];
  for (const file of proof.files) names.push(await fileNameOf(client, file.fileId));
  const { error } = await client.storage.from(bucket).remove(names);
  if (error !== null) throw new AgeProofStaffError('unreachable');
}
