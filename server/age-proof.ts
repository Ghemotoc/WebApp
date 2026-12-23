/**
 * Proof of age's parent or guardian link, server side (DIDIT-1b, boards H20b and H21; the
 * signed-link pattern of ADR 0011, copied from server/teacher-check.ts).
 *
 * The one address, POST /api/age-proof/guardian-link, with the member's own sign-in:
 * { guardianEmail, language }. A member whose face age check didn't match the date of birth, and
 * who has no ID of their own, asks a parent or guardian to send proof instead. The server makes a
 * random token (32 bytes), stores only its SHA-256 with the address through
 * begin_guardian_age_proof(), signed with AGE_CHECK_SECRET (so the member never learns the token
 * and can't answer for the parent), then emails the parent or guardian the link
 * /age-check/guardian#<token>. The token sits after "#", so it never reaches a server log or a
 * Referer header. Send again and Change email call the same address: the database replaces the
 * waiting link.
 * The email calls the member by the pen name they chose, or else by @username, never a real name
 * (Robert, 11 Dec 2026), and asks for both documents whole, with nothing covered (Robert, 11 Dec
 * 2026: a covered document is too easy to fake).
 * Opening the link needs no server here: the page reads guardian_age_proof_request(token) itself,
 * and gets its upload addresses from the Edge Function age-proofs.
 * No service key is used (CLAUDE.md rule 2), and nothing about the people or the email is logged
 * (rule 12). Who calls it: functions/api/age-proof/[[path]].ts on Cloudflare,
 * server/pages-functions-plugin.ts locally; src/features/age-check/api/ageProof.ts.
 */
import englishEmail from '../src/locales/en/email.json';
import romanianEmail from '../src/locales/ro/email.json';
import {
  guardianLinkRequestSchema,
  type AgeProofLanguage,
  type GuardianLinkFailure,
} from '../src/schemas/ageProof';

import { writtenLanguageFor, type WrittenLanguage } from '../src/schemas/interfaceLanguages';
import type { EmailSender, OutgoingEmail, SendEmail } from './contact';
import { letterBrand, letterEmail } from './letter-email';
import { consentDate } from './parent-consent/emails';
import { newConsentToken, userIdOf } from './parent-consent/shared';
import { bearerToken } from './picture-check';
import { textOf } from './send-email';
import { hmacHex } from './signup-context';

/** What the handler needs from its surroundings. */
export interface AgeProofOptions {
  supabaseUrl: string;
  anonKey: string;
  /** AGE_CHECK_SECRET; the same value is in Vault as age_check_secret. */
  secret: string | undefined;
  sender: EmailSender;
  productName: string;
  companyName: string;
  sendEmail: SendEmail;
  readOverrides: (locale: string) => Promise<Map<string, string>>;
}

/** The texts of one language, as in email.json. */
type EmailTexts = Record<string, string | Record<string, string>>;

/** The bundled default texts. */
const defaultTexts: Record<WrittenLanguage, EmailTexts> = {
  ro: romanianEmail,
  en: englishEmail,
};

/** The answer's HTTP status for each failure. */
const statusForFailure: Record<GuardianLinkFailure, number> = {
  signed_out: 401,
  invalid: 400,
  own_email: 422,
  not_available: 409,
  too_soon: 429,
  unavailable: 503,
};

/** The database hints a refused request maps to; bad_email is the form's own check missed. */
const failureForHint: Record<string, GuardianLinkFailure> = {
  own_email: 'own_email',
  not_available: 'not_available',
  too_soon: 'too_soon',
  bad_email: 'invalid',
  unknown_language: 'invalid',
};

/** What begin_guardian_age_proof() answers. */
interface StoredLink {
  /** The pen name, or else @username: what the email calls the member. */
  displayName: string;
  expiresAt: string;
}

/**
 * A JSON answer that no cache keeps.
 *
 * @returns the response
 */
function json(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' },
  });
}

/**
 * A failure as JSON, with its status.
 *
 * @returns the response
 */
function fail(failure: GuardianLinkFailure): Response {
  return json({ error: failure }, statusForFailure[failure]);
}

/**
 * Stores the signed link as the member (their token), so auth.uid() is theirs.
 *
 * @returns the name and expiry for the email, or the failure the database's hint maps to
 */
async function storeLink(
  options: AgeProofOptions & { secret: string },
  accessToken: string,
  request: { userId: string; email: string; language: AgeProofLanguage; hash: string },
): Promise<StoredLink | { failure: GuardianLinkFailure }> {
  // Step 1: the signature the database checks: "guardian|<user>|<email>|<language>|<hash>".
  const signature = await hmacHex(
    `guardian|${request.userId}|${request.email}|${request.language}|${request.hash}`,
    options.secret,
  );
  // Step 2: the call, as the member.
  const response = await fetch(`${options.supabaseUrl}/rest/v1/rpc/begin_guardian_age_proof`, {
    method: 'POST',
    headers: {
      apikey: options.anonKey,
      Authorization: `Bearer ${accessToken}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      guardian_email: request.email,
      language: request.language,
      token_hash: request.hash,
      signature,
    }),
  }).catch(() => null);
  if (response === null) return { failure: 'unavailable' };
  // Step 3: the answer, or the reason it was refused.
  const parsed = (await response.json().catch(() => null)) as {
    display_name?: string;
    expires_at?: string;
    hint?: string;
  } | null;
  if (response.ok && typeof parsed?.expires_at === 'string') {
    return { displayName: parsed.display_name ?? '', expiresAt: parsed.expires_at };
  }
  return { failure: failureForHint[parsed?.hint ?? ''] ?? 'unavailable' };
}

/**
 * Writes the email with the link, in the language the member picked for it, with the admins'
 * wording laid over the file text ("email:ageProof.*" overrides, S1-E11-19; {{link}} is locked).
 *
 * @returns the email, ready to send
 */
async function linkEmail(
  options: AgeProofOptions,
  to: string,
  pickedLanguage: AgeProofLanguage,
  values: { link: string; name: string; deadline: string },
): Promise<OutgoingEmail> {
  // Step 1: the wording, with the admins' overrides and the values filled in. A language whose
  // emails aren't translated yet gets them in English (S1-E18-01; S1-E18-03).
  const language = writtenLanguageFor(pickedLanguage);
  const overrides = await options.readOverrides(language).catch(() => new Map<string, string>());
  const names = { productName: options.productName, companyName: options.companyName };
  const read = (path: string) =>
    textOf(defaultTexts[language], overrides, path, names)
      .split('{{link}}')
      .join(values.link)
      .split('{{name}}')
      .join(values.name)
      .split('{{deadline}}')
      .join(values.deadline);
  const lines = [
    'ageProof.guardianBody',
    'ageProof.guardianAction',
    'ageProof.guardianPrivacy',
    'ageProof.guardianDeadline',
  ];
  // Step 2: the plain text and the branded layout (server/letter-email.ts).
  return letterEmail({
    to,
    subject: read('ageProof.guardianSubject'),
    language,
    lines: lines.map(read),
    signOff: read('signOff'),
    pasteLabel: read('pasteLink'),
    brand: letterBrand({
      ...names,
      supportEmail: options.sender.email,
      siteUrl: new URL(values.link).origin,
    }),
  });
}

/**
 * POST guardian-link: a new link for a parent or guardian (board H20b, Send link, Send again and
 * Change email).
 *
 * @returns { sent: true, expiresAt }, or { error } with its status
 */
async function sendLink(
  request: Request,
  options: AgeProofOptions & { secret: string },
): Promise<Response> {
  // Step 1: the member's own sign-in and a valid address and language.
  const accessToken = bearerToken(request);
  const userId = accessToken === null ? null : userIdOf(accessToken);
  if (accessToken === null || userId === null) return fail('signed_out');
  const parsed = guardianLinkRequestSchema.safeParse(await request.json().catch(() => null));
  if (!parsed.success) return fail('invalid');
  const { guardianEmail, language } = parsed.data;
  // Step 2: a token the member never sees; the database keeps only its hash.
  const { token, hash } = await newConsentToken();
  const stored = await storeLink(options, accessToken, {
    userId,
    email: guardianEmail,
    language,
    hash,
  });
  if ('failure' in stored) return fail(stored.failure);
  // Step 3: the email with the link; the token goes after "#".
  const link = `${new URL(request.url).origin}/age-check/guardian#${token}`;
  const email = await linkEmail(options, guardianEmail, language, {
    link,
    name: stored.displayName,
    deadline: consentDate(stored.expiresAt, language),
  });
  const isSent = await options.sendEmail(email, options.sender).then(
    () => true,
    () => false,
  );
  return isSent ? json({ sent: true, expiresAt: stored.expiresAt }, 200) : fail('unavailable');
}

/**
 * Answers every /api/age-proof/ address.
 *
 * @param request - the request
 * @param options - the database, the secret and the email sender
 * @returns the answer; 404 for an unknown address; 503 without the secret
 * Errors: none thrown; nothing is logged.
 */
export async function handleAgeProof(
  request: Request,
  options: AgeProofOptions,
): Promise<Response> {
  const path = new URL(request.url).pathname.replace(/^\/api\/age-proof\//, '');
  // Step 1: without the secret nothing can be signed.
  if (!options.secret) return fail('unavailable');
  // Step 2: the address.
  if (request.method === 'POST' && path === 'guardian-link') {
    return sendLink(request, { ...options, secret: options.secret });
  }
  return json({ error: 'not_found' }, 404);
}
