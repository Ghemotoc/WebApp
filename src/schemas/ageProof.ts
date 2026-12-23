/**
 * Proof of age's contract (DIDIT-1b, boards H20, H20b and H21): what the screens send to
 * /api/age-proof/… and the Edge Function age-proofs, and what comes back. Shared by the screens
 * (src/features/age-check/), the Pages Function (server/age-proof.ts) and the Edge Function
 * (supabase/functions/age-proofs/), so all three check the same rules. Imported with a relative
 * path because Cloudflare's functions build doesn't know the "@/" alias.
 */
import { z } from 'zod';

import { interfaceLanguages } from './interfaceLanguages';

/**
 * The languages the parent's or guardian's email can be in (board H20b). The form offers the open
 * ones, and the database refuses a closed one (S1-E18-01).
 */
export const ageProofLanguages = interfaceLanguages;
export type AgeProofLanguage = (typeof ageProofLanguages)[number];

/** The kinds of document a member may send; the database's age_proof_files check has the same list. */
export const ageProofDocumentKinds = [
  'passport',
  'id_card',
  'driving_licence',
  'birth_certificate',
  'school_card',
] as const;
export type AgeProofDocumentKind = (typeof ageProofDocumentKinds)[number];

/** The file endings a proof may have (the age-proofs bucket's allowed types), lower case. */
export const ageProofFileEndings = ['jpg', 'jpeg', 'png', 'webp', 'pdf'] as const;
export type AgeProofFileEnding = (typeof ageProofFileEndings)[number];

/** The largest file the bucket takes: 10 MB. */
export const ageProofMaxBytes = 10 * 1024 * 1024;

/** The member asks for a link for a parent or guardian: their email and the email's language. */
export const guardianLinkRequestSchema = z.object({
  guardianEmail: z.string().trim().toLowerCase().email().max(254),
  language: z.enum(ageProofLanguages),
});
export type GuardianLinkRequest = z.infer<typeof guardianLinkRequestSchema>;

/** Why a link couldn't be sent, as the screen shows it (board H20b). */
export const guardianLinkFailures = [
  'signed_out',
  'invalid',
  'own_email',
  'not_available',
  'too_soon',
  'unavailable',
] as const;
export type GuardianLinkFailure = (typeof guardianLinkFailures)[number];

/** A failed request: one of the reasons above. */
export const guardianLinkFailureSchema = z.object({ error: z.enum(guardianLinkFailures) });

/** A sent link: when it stops working. */
export const guardianLinkSentSchema = z.object({ sent: z.literal(true), expiresAt: z.string() });

/**
 * The parent or guardian asks where to upload their two files (board H21): the link's token and
 * the two files' endings. The Edge Function answers with a signed upload address for each.
 */
export const guardianUploadRequestSchema = z.object({
  token: z.string().min(20).max(200),
  idEnding: z.enum(ageProofFileEndings),
  certificateEnding: z.enum(ageProofFileEndings),
});
export type GuardianUploadRequest = z.infer<typeof guardianUploadRequestSchema>;

/** One signed upload address: the bucket path and the token Storage's uploadToSignedUrl needs. */
const signedUploadSchema = z.object({ path: z.string(), token: z.string() });

/** The Edge Function's answer: where each file goes. */
export const guardianUploadAnswerSchema = z.object({
  id: signedUploadSchema,
  certificate: signedUploadSchema,
});
export type GuardianUploadAnswer = z.infer<typeof guardianUploadAnswerSchema>;

/**
 * The file ending of a picked file, if it is one the bucket takes.
 *
 * @param fileName - the picked file's name
 * @returns the ending in lower case, or null for any other kind of file
 */
export function ageProofEndingOf(fileName: string): AgeProofFileEnding | null {
  const ending = fileName.split('.').pop()?.toLowerCase() ?? '';
  const known = ageProofFileEndings as readonly string[];
  return known.includes(ending) ? (ending as AgeProofFileEnding) : null;
}
