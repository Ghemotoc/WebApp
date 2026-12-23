/**
 * Proof of age: the calls behind boards H10b, H20, H20b, H21 and H22 (DIDIT-1b; Robert, 11 Dec
 * 2026). When the face check and the date of birth don't match (or a manual check is open), the
 * member sends one whole document, or asks a parent or guardian to send theirs with the member's
 * birth certificate. A person on the team decides, and the files are deleted when they do (30 days
 * at most; CLAUDE.md rule 5).
 *
 * Who calls it: ../hooks/useAgeProof.ts, ../hooks/useGuardianProof.ts and the proof pages.
 * What it calls next:
 * - Storage, bucket age-proofs: the member's own file under a random name (policy
 *   age_proofs_insert_own), then submit_age_proof() (…_didit1b_proof_of_age.sql);
 * - POST /api/age-proof/guardian-link (server/age-proof.ts): the signed link email;
 * - guardian_age_proof_request(), submit_guardian_age_proof() and decline_guardian_age_proof():
 *   the parent's or guardian's page, keyed by the token after "#" in the link;
 * - the age-proofs Edge Function (supabase/functions/age-proofs): two signed upload addresses for
 *   the parent's or guardian's files, since they have no account.
 */
import type { AppSupabaseClient } from '@/lib/supabase';
import { isInterfaceLanguage, type InterfaceLanguage } from '@/schemas/interfaceLanguages';
import {
  endingForPreparedType,
  PicturePreparationError,
  preparePicture,
} from '@/features/pictures/lib/preparePicture';

import {
  ageProofMaxBytes,
  guardianLinkFailureSchema,
  guardianLinkSentSchema,
  guardianUploadAnswerSchema,
  type AgeProofDocumentKind,
  type GuardianLinkFailure,
  type GuardianLinkRequest,
} from '../../../schemas/ageProof';

/** The Storage bucket that holds proof files; only staff who handle accounts can read it. */
const bucket = 'age-proofs';

/** The file types a person may pick (JPG, PNG or PDF, as the boards say; WebP comes from a redraw). */
export const ageProofPickTypes = ['image/jpeg', 'image/png', 'application/pdf'] as const;

/** A picture is redrawn this big at most: large enough to read every line of a document. */
const proofLongestSide = 2800;

/** Why sending proof didn't work: the file's own reasons and the database's. */
export type AgeProofFailure =
  'wrong_type' | 'too_big' | 'no_file' | 'unknown_kind' | 'not_available' | 'unavailable';

/** A step that didn't work, with the reason the page shows. */
export class AgeProofError extends Error {
  readonly failure: AgeProofFailure;

  constructor(failure: AgeProofFailure) {
    super(`Proof of age wasn't sent: ${failure}`);
    this.failure = failure;
  }
}

/**
 * Gets one chosen file ready: a picture is redrawn with only its pixels (its location data and
 * other details go, GDPR data minimisation); a PDF goes as it is.
 *
 * @param file - the chosen file
 * @returns the file to upload and its ending
 * @throws AgeProofError wrong_type or too_big
 */
export async function prepareAgeProofFile(file: File): Promise<{ file: File; ending: string }> {
  if (!ageProofPickTypes.some((type) => type === file.type)) throw new AgeProofError('wrong_type');
  if (file.size > ageProofMaxBytes) throw new AgeProofError('too_big');
  if (file.type === 'application/pdf') return { file, ending: 'pdf' };
  const prepared = await preparePicture(file, proofLongestSide).catch((error: unknown) => {
    throw error instanceof PicturePreparationError ? new AgeProofError('wrong_type') : error;
  });
  if (prepared.size > ageProofMaxBytes) throw new AgeProofError('too_big');
  return { file: prepared, ending: endingForPreparedType(prepared.type) };
}

/**
 * The failure a database refusal means, from its hint.
 *
 * @param hint - the error's hint
 * @returns the failure
 */
function failureFromHint(hint: string | undefined): AgeProofFailure {
  if (hint === 'no_file' || hint === 'unknown_kind' || hint === 'not_available') return hint;
  return 'unavailable';
}

/**
 * Sends the member's own document (board H20): uploads it, then puts it in the manual check.
 *
 * @param client - the shared Supabase client
 * @param kind - the kind of document picked
 * @param file - the chosen file
 * @returns the latest date the file is deleted (yyyy-mm-dd)
 * @throws AgeProofError with the reason the page shows
 */
export async function sendOwnAgeProof(
  client: AppSupabaseClient,
  kind: AgeProofDocumentKind,
  file: File,
): Promise<string | null> {
  // Step 1: the file itself, under a random name, never the user ID (architecture 1.6).
  const proof = await prepareAgeProofFile(file);
  const path = `${crypto.randomUUID()}.${proof.ending}`;
  const stored = await client.storage
    .from(bucket)
    .upload(path, proof.file, { contentType: proof.file.type });
  if (stored.error !== null) throw new AgeProofError('not_available');
  // Step 2: the manual check takes it; an earlier file goes, and so does a link sent to a parent.
  const { data, error } = await client.rpc('submit_age_proof', {
    document_kind: kind,
    object_name: path,
  });
  if (error !== null) throw new AgeProofError(failureFromHint(error.hint));
  return (data as { delete_by?: string | null } | null)?.delete_by ?? null;
}

/** A link email that didn't go, with the reason the page shows. */
export class GuardianLinkError extends Error {
  readonly failure: GuardianLinkFailure;

  constructor(failure: GuardianLinkFailure) {
    super(`The link to a parent or guardian wasn't sent: ${failure}`);
    this.failure = failure;
  }
}

/**
 * Emails a parent or guardian a private link (board H20b). Our server makes the token, signs the
 * request for the database and sends the email; the app never sees the token.
 *
 * @param client - the shared Supabase client (for the sign-in token)
 * @param request - the email and the language of the email
 * @returns when the link stops working
 * @throws GuardianLinkError signed_out, invalid, own_email, not_available, too_soon or unavailable
 */
export async function sendGuardianLink(
  client: AppSupabaseClient,
  request: GuardianLinkRequest,
): Promise<string> {
  // Step 1: the person's own sign-in token; our server acts only as them.
  const { data } = await client.auth.getSession();
  const token = data.session?.access_token;
  if (token === undefined) throw new GuardianLinkError('signed_out');
  // Step 2: the request; a network failure reads as "unavailable".
  const response = await fetch('/api/age-proof/guardian-link', {
    method: 'POST',
    headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
    body: JSON.stringify(request),
  }).catch(() => null);
  if (response === null) throw new GuardianLinkError('unavailable');
  const body: unknown = await response.json().catch(() => null);
  // Step 3: the answer, checked against the shared contract.
  const sent = guardianLinkSentSchema.safeParse(body);
  if (response.ok && sent.success) return sent.data.expiresAt;
  const failed = guardianLinkFailureSchema.safeParse(body);
  throw new GuardianLinkError(failed.success ? failed.data.error : 'unavailable');
}

/** Where a parent's or guardian's link stands. */
export type GuardianLinkState = 'ok' | 'used' | 'declined' | 'expired' | 'gone';

/** What the parent's or guardian's page shows (board H21): the member's name, never more. */
export interface GuardianProofRequest {
  state: GuardianLinkState;
  /** The pen name the member chose, or else @username; never a real name (Robert, 11 Dec 2026). */
  displayName: string | null;
  language: InterfaceLanguage | null;
  expiresAt: string | null;
}

/** What guardian_age_proof_request() answers. */
interface GuardianRequestRow {
  outcome: string;
  display_name?: string | null;
  language?: string | null;
  expires_at?: string | null;
}

/** The link states the page knows; anything else reads as gone. */
const linkStates: GuardianLinkState[] = ['ok', 'used', 'declined', 'expired'];

/**
 * A row's state in the app's words.
 *
 * @returns the state
 */
function stateOf(outcome: string | undefined): GuardianLinkState {
  return linkStates.find((each) => each === outcome) ?? 'gone';
}

/**
 * Reads what a link is for.
 *
 * @param client - the shared Supabase client (signed out is fine: the token is the key)
 * @param token - the token after "#" in the link
 * @returns the request
 * Errors: throws when the database can't be reached.
 */
export async function fetchGuardianProofRequest(
  client: AppSupabaseClient,
  token: string,
): Promise<GuardianProofRequest> {
  const { data, error } = await client.rpc('guardian_age_proof_request', { token });
  if (error !== null) throw new Error(`Could not read the link: ${error.message}`);
  const row = data as unknown as GuardianRequestRow;
  const language = isInterfaceLanguage(row.language) ? row.language : null;
  return {
    state: stateOf(row.outcome),
    displayName: row.display_name ?? null,
    language,
    expiresAt: row.expires_at ?? null,
  };
}

/** The parent's or guardian's two files and the tick (board H21). */
export interface GuardianProofFiles {
  guardianId: File;
  birthCertificate: File;
  isGuardian: boolean;
}

/** What sending the two files did. */
export type GuardianSendOutcome =
  { kind: 'sent'; deleteBy: string | null } | { kind: 'link'; state: GuardianLinkState };

/**
 * Asks the age-proofs Edge Function for two signed upload addresses.
 *
 * @returns the two places, or the link's state when it no longer works
 * @throws AgeProofError unavailable
 */
async function signedPlaces(
  client: AppSupabaseClient,
  token: string,
  endings: { id: string; certificate: string },
) {
  const answer = await client.functions.invoke('age-proofs', {
    body: { token, idEnding: endings.id, certificateEnding: endings.certificate },
  });
  if (answer.error === null) {
    const places = guardianUploadAnswerSchema.safeParse(answer.data);
    if (places.success) return places.data;
  }
  // A link that ended answers 409 with its state.
  const context: unknown = (answer.error as { context?: unknown } | null)?.context;
  if (context instanceof Response && context.status === 409) {
    const body = (await context.json().catch(() => null)) as { error?: string } | null;
    return { state: stateOf(body?.error) };
  }
  throw new AgeProofError('unavailable');
}

/**
 * Sends the parent's or guardian's ID and the member's birth certificate (board H21).
 *
 * @param client - the shared Supabase client (signed out is fine)
 * @param token - the token after "#" in the link
 * @param files - the two files and the tick
 * @returns sent with the latest delete date, or the link's state when it no longer works
 * @throws AgeProofError wrong_type, too_big, no_file or unavailable
 */
export async function sendGuardianAgeProof(
  client: AppSupabaseClient,
  token: string,
  files: GuardianProofFiles,
): Promise<GuardianSendOutcome> {
  // Step 1: both files ready (pictures lose their hidden details).
  const id = await prepareAgeProofFile(files.guardianId);
  const certificate = await prepareAgeProofFile(files.birthCertificate);
  // Step 2: two signed places in the private bucket, one for each file.
  const places = await signedPlaces(client, token, {
    id: id.ending,
    certificate: certificate.ending,
  });
  if ('state' in places) return { kind: 'link', state: places.state };
  const storage = client.storage.from(bucket);
  const uploads = await Promise.all([
    storage.uploadToSignedUrl(places.id.path, places.id.token, id.file),
    storage.uploadToSignedUrl(places.certificate.path, places.certificate.token, certificate.file),
  ]);
  if (uploads.some((upload) => upload.error !== null)) throw new AgeProofError('unavailable');
  // Step 3: the manual check takes both; the link is used once.
  const { data, error } = await client.rpc('submit_guardian_age_proof', {
    token,
    is_guardian: files.isGuardian,
  });
  if (error !== null) throw new AgeProofError(failureFromHint(error.hint));
  const row = data as { outcome?: string; delete_by?: string | null };
  if (row.outcome !== 'ok') return { kind: 'link', state: stateOf(row.outcome) };
  return { kind: 'sent', deleteBy: row.delete_by ?? null };
}

/**
 * "Not for me" (board H21): ends the link and tells the team.
 *
 * @param client - the shared Supabase client (signed out is fine)
 * @param token - the token after "#" in the link
 * Errors: throws when the database can't be reached.
 */
export async function declineGuardianAgeProof(
  client: AppSupabaseClient,
  token: string,
): Promise<void> {
  const { error } = await client.rpc('decline_guardian_age_proof', { token });
  if (error !== null) throw new Error(`Could not answer the link: ${error.message}`);
}
