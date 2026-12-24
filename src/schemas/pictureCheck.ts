/**
 * The picture check's contract: what the upload screens send to /api/picture-check and what comes
 * back (story S1-E10-05). Shared by the screens (src/features/pictures/) and the server
 * (server/picture-check.ts), so both check the same rules. Imported with a relative path because
 * Cloudflare's functions build doesn't know the "@/" alias.
 */
import { z } from 'zod';

import type { Database } from '../lib/database.types';

type PictureStatus = Database['public']['Enums']['picture_status'];

/**
 * Every status of the generated enum. The type check fails when the database adds or drops one, and
 * only these five words travel with the first download, not the whole list of database values
 * (bundle:check, S1-E18-25).
 */
const pictureStatuses: Record<PictureStatus, PictureStatus> = {
  pending: 'pending',
  passed: 'passed',
  held: 'held',
  approved: 'approved',
  removed: 'removed',
};

/** The longest original file name kept for the check (the stub reads it; nothing stores it). */
export const originalNameLimit = 200;

/** The request: which registered picture to check, and the file's own name for the stub. */
export const pictureCheckRequestSchema = z.object({
  pictureId: z.string().uuid(),
  originalName: z.string().max(originalNameLimit).default(''),
});

/** A checked request. */
export type PictureCheckRequest = z.infer<typeof pictureCheckRequestSchema>;

/** The answer: the picture's status after the check, from the generated enum (rule 14). */
export const pictureCheckResponseSchema = z.object({
  status: z.enum(pictureStatuses),
});

/** A checked answer. */
export type PictureCheckResponse = z.infer<typeof pictureCheckResponseSchema>;
