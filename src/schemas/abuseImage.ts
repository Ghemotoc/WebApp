/**
 * The contract for "Sexual image of a minor": what the staff screens send to /api/abuse-image and
 * what comes back (story S1-E10-18, REPORT-1; Nora, SAFETY, 22 and 23 Dec 2026). Shared by the
 * screens (src/features/moderation/api/abuseImage.ts) and the server (server/abuse-image.ts), so
 * both check the same rules. Imported with a relative path because Cloudflare's functions build
 * doesn't know the "@/" alias.
 */
import { z } from 'zod';

/** The request: the picture's case, the words for the police, the uploader's notice and the note. */
export const abuseImageRequestSchema = z.object({
  caseId: z.string().uuid(),
  /** What the police will read, because the picture itself is never kept. */
  policeDescription: z.string().trim().min(1).max(500),
  /** The uploader's two notices, in their language; the database holds both back. */
  pictureMessage: z.string().trim().min(1).max(4000),
  accountMessage: z.string().trim().min(1).max(4000),
  note: z.string().trim().min(1).max(2000),
});

/** A checked request. */
export type AbuseImageRequest = z.infer<typeof abuseImageRequestSchema>;

/** Where a suspected abuse image's file is, for "Try again" when it couldn't be deleted (S1-E10-27). */
export const abuseImageFileSchema = z.object({
  /** One of our buckets: small letters and hyphens only. */
  bucket: z.string().regex(/^[a-z-]{1,63}$/),
  /** No empty, "." or ".." part, so the address can only name one file in that bucket. */
  path: z
    .string()
    .max(1024)
    .refine((path) => path.split('/').every((part) => !['', '.', '..'].includes(part))),
});

/**
 * What "Try again" sends: the file the step just answered with, or the record of one still waiting on
 * Today or the case page (S1-E10-28), so those pages never learn where the file is.
 */
export const abuseImageRetrySchema = z.union([
  abuseImageFileSchema,
  z.object({ evidenceId: z.string().uuid() }),
]);

/** One such file. */
export type AbuseImageFile = z.infer<typeof abuseImageFileSchema>;

/**
 * What the database answers when the record is saved, as admin_reject_abuse_image() gives it. A staff account can't
 * be closed here, so the page must say that it is still open (Nora, SAFETY, 23 Dec 2026).
 */
export const abuseImageRecordSchema = z.object({
  /**
   * True when the account is closed now, by this press or before it; false for a staff account and
   * when this person has no right to close accounts (S1-E10-28).
   */
  accountClosed: z.boolean(),
  uploaderIsStaff: z.boolean(),
});

/** What the database did to the uploader's account. */
export type AbuseImageRecord = z.infer<typeof abuseImageRecordSchema>;

/** The server's answer: the same, and the file when it couldn't be deleted (S1-E10-27). */
export const abuseImageOutcomeSchema = abuseImageRecordSchema.extend({
  undeletedFile: abuseImageFileSchema.nullable(),
});

/** What the step did. */
export type AbuseImageOutcome = z.infer<typeof abuseImageOutcomeSchema>;

/**
 * Why the step didn't finish. `hidden_not_recorded` is the one a moderator must act on: nobody sees
 * the picture any more, but its record isn't saved, so the file is kept until they press again.
 * `file_not_deleted` answers only "Try again": the file is still there (S1-E10-27).
 */
export const abuseImageFailures = [
  'invalid',
  'signed_out',
  'not_allowed',
  'refused',
  'unreachable',
  'hidden_not_recorded',
  'file_not_deleted',
] as const;

/** One reason the step didn't finish. */
export type AbuseImageFailure = (typeof abuseImageFailures)[number];

/** The answer when it didn't finish. */
export const abuseImageFailureSchema = z.object({ error: z.enum(abuseImageFailures) });
