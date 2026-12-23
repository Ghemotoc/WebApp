/**
 * The contract of Delete now: what POST /api/delete-account-now answers (story S1-E13-16). The
 * request has no body: the person's own sign-in says whose account it is.
 *
 * Shared by the site (src/features/account-deletion/) and the server (server/delete-account-now.ts),
 * so both check the same shape. Imported with a relative path in server/, because Cloudflare's
 * functions build doesn't know the "@/" alias.
 */
import { z } from 'zod';

/** Why nothing was deleted: the hints of delete_my_account_now(), then our server's own. */
export const deleteNowFailures = [
  // Nobody is signed in, or the account is deleted already.
  'signed_out',
  // The last log-in is too old: the person logs in again first.
  'sign_in_again',
  // A staff account: an owner removes the staff role first.
  'staff_account',
  // The switch delete_now is off.
  'switched_off',
  // The database couldn't be reached.
  'unavailable',
] as const;
export type DeleteNowFailure = (typeof deleteNowFailures)[number];

/** The account is deleted. emailSent says whether the email that confirms it left. */
export const deleteNowAnswerSchema = z.object({ emailSent: z.boolean() });

/** Nothing was deleted, and why. */
export const deleteNowErrorSchema = z.object({ error: z.enum(deleteNowFailures) });

/** What delete_my_account_now() answers our server: where the one email goes, and its words. */
export const goodbyeSchema = z.object({
  email: z.string().nullable(),
  language: z.string().nullable(),
  handle: z.string().nullable(),
});
export type Goodbye = z.infer<typeof goodbyeSchema>;
