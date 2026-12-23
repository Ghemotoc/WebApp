/**
 * Delete now, server side (story S1-E13-16; Robert, 4 Dec 2026, 19:49 UTC; GDPR art. 17).
 *
 * POST /api/delete-account-now, with the person's own sign-in and no body:
 * 1. delete_my_account_now() checks the switch and the fresh log-in, deletes the account and ends every
 *    session. It answers the email address, the language and the username, read just before;
 * 2. one email confirms it, from the support inbox. The address lives only in this request: it is never
 *    stored or logged (CLAUDE.md rule 12), so a failed email can't be sent again later. It is tried
 *    twice, and the answer says whether it left.
 * Why the server and not the browser: after the deletion nobody can look the address up any more.
 * No service key is used (CLAUDE.md rule 2): the database decides with the person's own sign-in.
 * Texts: email.json "accountDeletedNow", with the admins' wording laid over it (S1-E11-19).
 * Who calls it: functions/api/delete-account-now.ts on Cloudflare, server/pages-functions-plugin.ts
 * locally (the email goes to Mailpit); src/features/account-deletion/api/deleteAccountNow.ts.
 */
import englishEmail from '../src/locales/en/email.json';
import romanianEmail from '../src/locales/ro/email.json';
import {
  deleteNowFailures,
  goodbyeSchema,
  type DeleteNowFailure,
  type Goodbye,
} from '../src/schemas/deleteAccountNow';
import { writtenLanguageFor } from '../src/schemas/interfaceLanguages';

import type { EmailSender, OutgoingEmail, SendEmail } from './contact';
import { letterBrand, letterEmail } from './letter-email';
import { fillPlaceholders } from './notification-emails';
import { bearerToken } from './picture-check';
import { textOf } from './send-email';

/** The bundled default texts, by language. */
const defaultTexts = { ro: romanianEmail, en: englishEmail };

/** What the handler needs from its surroundings. */
export interface DeleteAccountNowOptions {
  supabaseUrl: string;
  anonKey: string;
  /** The support inbox: the email comes from it, so a reply reaches a person. */
  sender: EmailSender;
  productName: string;
  companyName: string;
  sendEmail: SendEmail;
  /** The live "email:" overrides of a language; a failure falls back to the file text. */
  readOverrides: (locale: string) => Promise<Map<string, string>>;
}

/** The answer's HTTP status for each failure. */
const statusForFailure: Record<DeleteNowFailure, number> = {
  signed_out: 401,
  sign_in_again: 409,
  staff_account: 403,
  switched_off: 403,
  unavailable: 503,
};

/**
 * A JSON answer that no cache keeps.
 *
 * @returns the response
 */
function json(body: unknown, status: number): Response {
  return Response.json(body, { status, headers: { 'Cache-Control': 'no-store' } });
}

/**
 * A failure as JSON, with its status.
 *
 * @returns the response
 */
function fail(failure: DeleteNowFailure): Response {
  return json({ error: failure }, statusForFailure[failure]);
}

/**
 * Deletes the account as the signed-in person.
 *
 * @param accessToken - the person's own sign-in
 * @param options - the database
 * @returns what the email needs, or why nothing was deleted
 */
async function deleteInDatabase(
  accessToken: string,
  options: DeleteAccountNowOptions,
): Promise<Goodbye | DeleteNowFailure> {
  const response = await fetch(`${options.supabaseUrl}/rest/v1/rpc/delete_my_account_now`, {
    method: 'POST',
    headers: {
      apikey: options.anonKey,
      Authorization: `Bearer ${accessToken}`,
      'Content-Type': 'application/json',
    },
    body: '{}',
  }).catch(() => null);
  if (response === null) return 'unavailable';
  const body = (await response.json().catch(() => null)) as unknown;
  // Step 1: a refusal carries one of the hints we know; an expired sign-in answers 401.
  if (!response.ok) {
    const hint = (body as { hint?: unknown } | null)?.hint;
    const known = deleteNowFailures.find((failure) => failure === hint);
    return known ?? (response.status === 401 ? 'signed_out' : 'unavailable');
  }
  // Step 2: the account is deleted. An answer we can't read only means there is no email to send.
  const goodbye = goodbyeSchema.safeParse(body);
  return goodbye.success ? goodbye.data : { email: null, language: null, handle: null };
}

/**
 * Writes the email that confirms the deletion.
 *
 * @param to - the address the account had
 * @param goodbye - the language and the username
 * @param siteUrl - the site's address, where the email's logo is served
 * @param options - the names and the admins' wording
 * @returns the email, ready to send
 */
export async function deletedEmail(
  to: string,
  goodbye: Goodbye,
  siteUrl: string,
  options: DeleteAccountNowOptions,
): Promise<OutgoingEmail> {
  const language = writtenLanguageFor(goodbye.language);
  const overrides = await options.readOverrides(language).catch(() => new Map<string, string>());
  const names = {
    productName: options.productName,
    companyName: options.companyName,
    supportEmail: options.sender.email,
  };
  const read = (path: string) =>
    fillPlaceholders(textOf(defaultTexts[language], overrides, path, names), {
      handle: goodbye.handle ?? '',
    });
  // An account that never chose a username is named by the product alone.
  const body = goodbye.handle === null ? 'bodyNoHandle' : 'body';
  return letterEmail({
    to,
    subject: read('accountDeletedNow.subject'),
    language,
    lines: [body, 'stays', 'notYou'].map((line) => read(`accountDeletedNow.${line}`)),
    signOff: read('signOff'),
    pasteLabel: read('pasteLink'),
    brand: letterBrand({ ...names, siteUrl }),
  });
}

/**
 * Sends an email, with one more try when the first fails.
 *
 * @returns true when it left
 */
async function sendWithOneRetry(
  email: OutgoingEmail,
  options: DeleteAccountNowOptions,
): Promise<boolean> {
  for (let attempt = 1; attempt <= 2; attempt += 1) {
    const hasLeft = await options.sendEmail(email, options.sender).then(
      () => true,
      () => false,
    );
    if (hasLeft) return true;
  }
  return false;
}

/**
 * Answers POST /api/delete-account-now.
 *
 * @param request - the request, with the person's sign-in as its bearer token
 * @param options - the database, the names and the email sender
 * @returns { emailSent } once the account is deleted, or { error } with its status; 405 for another
 *   method. Errors: none thrown; nothing is logged.
 */
export async function handleDeleteAccountNow(
  request: Request,
  options: DeleteAccountNowOptions,
): Promise<Response> {
  if (request.method !== 'POST') return json({ error: 'method_not_allowed' }, 405);
  // Step 1: the person's own sign-in.
  const accessToken = bearerToken(request);
  if (accessToken === null) return fail('signed_out');
  // Step 2: the deletion, all of it in one database transaction.
  const goodbye = await deleteInDatabase(accessToken, options);
  if (typeof goodbye === 'string') return fail(goodbye);
  // Step 3: the one email, to the address the account had.
  if (goodbye.email === null) return json({ emailSent: false }, 200);
  const siteUrl = new URL(request.url).origin;
  const email = await deletedEmail(goodbye.email, goodbye, siteUrl, options);
  return json({ emailSent: await sendWithOneRetry(email, options) }, 200);
}
