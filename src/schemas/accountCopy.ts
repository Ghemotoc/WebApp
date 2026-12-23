/**
 * The contract of a banned person's data copy, for the one address that needs our server: a chapter
 * picture of the copy (S1-E13-10). Shared by the page (src/features/account-copy/) and the server
 * (server/account-copy-picture.ts), so both check the same rules. Imported with a relative path
 * because Cloudflare's functions build doesn't know the "@/" alias.
 */
import { z } from 'zod';

/** The link's token and the picture's path in the chapter-images bucket: two or more plain parts. */
export const accountCopyPictureRequestSchema = z.object({
  token: z.string().regex(/^[A-Za-z0-9_-]{1,200}$/),
  path: z
    .string()
    .max(300)
    .regex(/^[A-Za-z0-9_-]+(\/[A-Za-z0-9_-]+)*\/[A-Za-z0-9_-]+\.[a-z0-9]{2,5}$/),
});

/** Why there is no address for a picture. */
export type AccountCopyPictureFailure = 'invalid' | 'not_found' | 'unavailable';
