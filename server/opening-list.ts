/**
 * The opening emails of "Tell me when you open here" (bundle G5, part a; story S1-E2-10; Robert,
 * 7 Nov 2026, 11:57 UTC: when a country opens "the email goes out and people have 7 days to
 * activate").
 *
 * Joining the list ended on 30 Nov 2026, when sign-up opened to every country (Robert; MARKETS-3):
 * the "not open in your country" page, its form and POST /api/opening-list are gone. What stays,
 * for the people already on the list: the confirm and remove links in the emails they were sent
 * (/open-here, OpenHerePage) and the opening emails below.
 *
 * The opening emails (handleOpeningEmails, POST /api/opening-emails): the database wakes us every
 * 5 minutes while emails are due (run_opening_email_worker(), with the notification emails'
 * worker key); we claim them, send "We're open in <country>" with a link to sign up, and mark what
 * left.
 * Texts: email.json "openingList", with the admins' wording laid over it (S1-E11-19).
 * Never logged: addresses, keys or tokens (CLAUDE.md rule 12).
 * Who calls it: functions/api/opening-emails.ts on Cloudflare, server/pages-functions-plugin.ts
 * locally (emails go to Mailpit).
 */
import englishEmail from '../src/locales/en/email.json';
import romanianEmail from '../src/locales/ro/email.json';

import type { EmailSender, OutgoingEmail, SendEmail } from './contact';
import { fillPlaceholders } from './notification-emails';
import { letterBrand, letterEmail } from './letter-email';
import { textOf } from './send-email';
import { writtenLanguageFor } from '../src/schemas/interfaceLanguages';

/** The texts of one language, as in email.json. */
type EmailTexts = Record<string, string | Record<string, string>>;

/** The languages of these emails. */
type OpeningLanguage = 'ro' | 'en';

/** The bundled default texts. */
const defaultTexts: Record<OpeningLanguage, EmailTexts> = { ro: romanianEmail, en: englishEmail };

/** What the opening email handler needs from its surroundings. */
interface SharedOptions {
  supabaseUrl: string;
  anonKey: string;
  /** Who the emails come from: the support inbox. */
  sender: EmailSender;
  productName: string;
  companyName: string;
  sendEmail: SendEmail;
  /** The live "email:" overrides of a locale; failures fall back to the file text. */
  readOverrides: (locale: string) => Promise<Map<string, string>>;
}

/** What the opening email worker needs. */
export interface OpeningEmailOptions extends SharedOptions {
  /** EMAIL_WORKER_KEY; without it nothing is sent (503). */
  workerKey: string | undefined;
}

/** One due opening email, as opening_email_worker_claim() answers it. */
export interface ClaimedOpeningEmail {
  id: string;
  to: string;
  country_code: string;
  language: string;
}

/** A JSON answer that is never cached. */
function jsonAnswer(body: unknown, status: number): Response {
  return Response.json(body, { status, headers: { 'Cache-Control': 'no-store' } });
}

/**
 * Calls one database function with the public key; the function itself checks the signature or
 * the worker key.
 *
 * @returns the response, or null when the database can't be reached
 */
function callDatabase(
  name: string,
  body: unknown,
  connection: { supabaseUrl: string; anonKey: string },
): Promise<Response | null> {
  return fetch(`${connection.supabaseUrl}/rest/v1/rpc/${name}`, {
    method: 'POST',
    headers: {
      apikey: connection.anonKey,
      Authorization: `Bearer ${connection.anonKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(body),
  }).catch(() => null);
}

/**
 * The country's name in a language, for the emails ("France", "Franța").
 *
 * @param countryCode - ISO alpha-2
 * @param language - the email's language
 * @returns the name, or the code when the runtime doesn't know it
 */
export function countryNameIn(countryCode: string, language: OpeningLanguage): string {
  try {
    return new Intl.DisplayNames([language], { type: 'region' }).of(countryCode) ?? countryCode;
  } catch {
    return countryCode;
  }
}

/**
 * A text reader for one language, with the admins' overrides read once.
 *
 * @returns a function that reads one "openingList" text and fills its placeholders
 */
async function readerFor(options: SharedOptions, language: OpeningLanguage) {
  const overrides = await options.readOverrides(language).catch(() => new Map<string, string>());
  const names = { productName: options.productName, companyName: options.companyName };
  return (path: string, values: Record<string, string> = {}) =>
    fillPlaceholders(textOf(defaultTexts[language], overrides, path, names), values);
}

/**
 * The layout's brand for the list's emails (server/letter-email.ts).
 *
 * @param siteUrl - the site's address, where the logo is served
 * @returns the brand
 */
function brandOf(options: SharedOptions, siteUrl: string) {
  return letterBrand({
    productName: options.productName,
    companyName: options.companyName,
    supportEmail: options.sender.email,
    siteUrl,
  });
}

/**
 * Writes the opening email: the country is open, sign up within 7 days.
 *
 * @returns the email, ready to send
 */
export async function openingEmail(
  options: SharedOptions,
  claimed: ClaimedOpeningEmail,
  siteUrl: string,
): Promise<OutgoingEmail> {
  const language: OpeningLanguage = writtenLanguageFor(claimed.language);
  const read = await readerFor(options, language);
  const values = {
    country: countryNameIn(claimed.country_code, language),
    signUpLink: `${siteUrl}/sign-up`,
  };
  const lines = ['openBody', 'openAction', 'openOnce'];
  return letterEmail({
    to: claimed.to,
    subject: read('openingList.openSubject', values),
    language,
    lines: lines.map((line) => read(`openingList.${line}`, values)),
    signOff: read('signOff'),
    pasteLabel: read('pasteLink'),
    brand: brandOf(options, siteUrl),
  });
}

/**
 * Sends each opening email, carrying on past a failure.
 *
 * @returns the IDs of the emails that left
 */
async function sendEach(
  claimedEmails: ClaimedOpeningEmail[],
  siteUrl: string,
  options: OpeningEmailOptions,
): Promise<string[]> {
  const sentIds: string[] = [];
  for (const claimed of claimedEmails) {
    try {
      await options.sendEmail(await openingEmail(options, claimed, siteUrl), options.sender);
      sentIds.push(claimed.id);
    } catch {
      // It stays due and is tried again once its claim runs out (at most 5 times).
    }
  }
  return sentIds;
}

/**
 * Answers POST /api/opening-emails.
 *
 * @param request - the call from run_opening_email_worker(), "Authorization: Bearer <worker key>"
 * @param options - the database, the key, the sender and how to send
 * @returns 200 with { sent, failed }; 401 for a wrong key; 503 when the key isn't set or the
 *   database can't be reached
 * Errors: none thrown; nothing is logged (CLAUDE.md rule 12).
 */
export async function handleOpeningEmails(
  request: Request,
  options: OpeningEmailOptions,
): Promise<Response> {
  // Step 1: only the database's own call, with the worker key.
  const workerKey = options.workerKey ?? '';
  if (workerKey === '') return jsonAnswer({ error: 'not_set_up' }, 503);
  const given = (request.headers.get('Authorization') ?? '').replace(/^Bearer\s+/i, '');
  if (given !== workerKey) return jsonAnswer({ error: 'not_allowed' }, 401);
  // Step 2: the due emails.
  const claim = await callDatabase(
    'opening_email_worker_claim',
    { worker_key: workerKey, batch_size: 50 },
    options,
  );
  if (claim === null || !claim.ok) return jsonAnswer({ error: 'unavailable' }, 503);
  const claimedEmails = (await claim.json()) as ClaimedOpeningEmail[];
  // Step 3: send, then mark only what left.
  const sentIds = await sendEach(claimedEmails, new URL(request.url).origin, options);
  if (sentIds.length > 0) {
    const marked = await callDatabase(
      'opening_email_worker_mark_sent',
      { worker_key: workerKey, email_ids: sentIds },
      options,
    );
    if (marked === null || !marked.ok) return jsonAnswer({ error: 'unavailable' }, 503);
  }
  return jsonAnswer({ sent: sentIds.length, failed: claimedEmails.length - sentIds.length }, 200);
}
