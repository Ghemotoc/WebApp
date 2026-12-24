/**
 * The emails about a missing age check (story S1-E2-31), missing proof of age outside the countries with
 * a check, and a missing parent's yes (S1-E2-32; Laura, LEGAL, 23 Dec 2026), so nobody loses their
 * stories without a warning.
 *
 * How it works (handleAgeCheckEmails, POST /api/age-check-emails):
 * 1. the database wakes us every hour while an email is due (run_age_check_email_worker(), with the
 *    notification emails' worker key), so only a call with that key is answered;
 * 2. age_check_email_claim() hands over the due emails: "new_country" once a member's country changes
 *    to one that asks for the check, "seven_days_left" 7 days before the last day to do it, "closing_seven_days_left"
 *    where staff close the account and nothing is deleted, "parent_seven_days_left" while a parent's
 *    yes is missing;
 * 3. each is written in the member's language and sent from the support inbox;
 * 4. age_check_email_mark_sent() marks each one that left; a failed one stays due and is tried again
 *    on the next run.
 * Texts: email.json "ageCheckEmail", with the admins' wording laid over it (S1-E11-19).
 * They are account emails, so they carry no unsubscribe link.
 * Never logged: addresses or keys (CLAUDE.md rule 12).
 * Who calls it: functions/api/age-check-emails.ts on Cloudflare, server/pages-functions-plugin.ts
 * locally (emails go to Mailpit).
 */
import englishEmail from '../src/locales/en/email.json';
import romanianEmail from '../src/locales/ro/email.json';

import type { EmailSender, OutgoingEmail, SendEmail } from './contact';
import { letterBrand, letterEmail } from './letter-email';
import { fillPlaceholders } from './notification-emails';
import { textOf } from './send-email';

/** The texts of one language, as in email.json. */
type EmailTexts = Record<string, string | Record<string, string>>;

/** The bundled default texts. */
const defaultTexts: Record<'ro' | 'en', EmailTexts> = { ro: romanianEmail, en: englishEmail };

/** What the worker needs from its surroundings. */
export interface AgeCheckEmailOptions {
  supabaseUrl: string;
  anonKey: string;
  /** EMAIL_WORKER_KEY; without it nothing is sent (503). */
  workerKey: string | undefined;
  /** The support inbox: the emails come from it, so a reply reaches a person. */
  sender: EmailSender;
  productName: string;
  companyName: string;
  sendEmail: SendEmail;
  /** The live "email:" overrides of a locale; failures fall back to the file text. */
  readOverrides: (locale: string) => Promise<Map<string, string>>;
}

/** Which email it is (age_check_email_due()). */
type AgeCheckEmailKind =
  'new_country' | 'seven_days_left' | 'closing_seven_days_left' | 'parent_seven_days_left';

/** Each email's subject in email.json "ageCheckEmail". */
const subjects: Record<AgeCheckEmailKind, string> = {
  new_country: 'countrySubject',
  seven_days_left: 'warningSubject',
  closing_seven_days_left: 'closingSubject',
  parent_seven_days_left: 'parentSubject',
};

/** One due email, as age_check_email_claim() answers it. */
export interface ClaimedAgeCheckEmail {
  id: string;
  kind: AgeCheckEmailKind;
  to: string;
  language: 'ro' | 'en';
  country_code: string;
  /** The last whole day to act, "2027-01-06"; the account is deleted or closed after it. */
  last_day: string;
  /** True when we asked for proof of age, so the button opens that page. */
  can_send_proof: boolean;
}

/** A JSON answer that is never cached. */
function jsonAnswer(body: unknown, status: number): Response {
  return Response.json(body, { status, headers: { 'Cache-Control': 'no-store' } });
}

/**
 * Calls one worker function with the public key; the function itself checks the worker key.
 *
 * @returns the response, or null when the database can't be reached
 */
function callDatabase(
  name: string,
  body: unknown,
  options: AgeCheckEmailOptions,
): Promise<Response | null> {
  return fetch(`${options.supabaseUrl}/rest/v1/rpc/${name}`, {
    method: 'POST',
    headers: {
      apikey: options.anonKey,
      Authorization: `Bearer ${options.anonKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(body),
  }).catch(() => null);
}

/**
 * Writes a calendar day out in words, the same day in every time zone.
 *
 * @param day - "2027-01-06"
 * @returns "6 January 2027" or "6 ianuarie 2027"
 */
function dayInWords(day: string, language: 'ro' | 'en'): string {
  // Day, month as a word, year: the date style of the site's English (Robert, 23 Dec 2026).
  const locale = language === 'ro' ? 'ro-RO' : 'en-GB';
  return new Intl.DateTimeFormat(locale, { dateStyle: 'long', timeZone: 'UTC' }).format(
    new Date(`${day}T00:00:00Z`),
  );
}

/** Names a country in the email's language; the code itself when the name isn't known. */
function countryInWords(countryCode: string, language: 'ro' | 'en'): string {
  try {
    return new Intl.DisplayNames([language], { type: 'region' }).of(countryCode) ?? countryCode;
  } catch {
    return countryCode;
  }
}

/** The texts an email is made of, in order: its lines after the subject. */
function linesFor(claimed: ClaimedAgeCheckEmail): string[] {
  // S1-E2-32: a parent's yes and proof of age each have one page to act on.
  if (claimed.kind === 'parent_seven_days_left') {
    return ['parentBody', 'parentAction', 'parentHelp', 'download', 'help'];
  }
  if (claimed.kind === 'closing_seven_days_left') {
    return ['closingBody', 'proofAction', 'proofHelp', 'download', 'help'];
  }
  const start =
    claimed.kind === 'new_country'
      ? ['countryBody', 'countryDeadline']
      : [claimed.can_send_proof ? 'warningProofBody' : 'warningCheckBody'];
  const action = claimed.can_send_proof
    ? ['proofAction', 'proofHelp']
    : ['checkAction', 'checkHelp'];
  return [...start, ...action, 'download', 'help'];
}

/** The page where the member can act. */
function actionPath(claimed: ClaimedAgeCheckEmail): string {
  if (claimed.kind === 'parent_seven_days_left') return '/parent-consent';
  const isAboutProof = claimed.can_send_proof || claimed.kind === 'closing_seven_days_left';
  return isAboutProof ? '/age-check/proof' : '/age-check';
}

/**
 * Writes one email.
 *
 * @param options - the names, the overrides and the sender
 * @param claimed - the email, from the claim
 * @param siteUrl - the site's origin, for the links and the logo
 * @returns the email, ready to send
 */
export async function ageCheckEmail(
  options: AgeCheckEmailOptions,
  claimed: ClaimedAgeCheckEmail,
  siteUrl: string,
): Promise<OutgoingEmail> {
  // Step 1: the member's language, with the admins' wording laid over the file text.
  const language = claimed.language === 'ro' ? 'ro' : 'en';
  const overrides = await options.readOverrides(language).catch(() => new Map<string, string>());
  const names = { productName: options.productName, companyName: options.companyName };
  const values = {
    country: countryInWords(claimed.country_code, language),
    date: dayInWords(claimed.last_day, language),
    link: `${siteUrl}${actionPath(claimed)}`,
    downloadLink: `${siteUrl}/settings#download-my-data`,
  };
  const read = (path: string) =>
    fillPlaceholders(textOf(defaultTexts[language], overrides, path, names), values);
  // Step 2: the plain text and the branded layout (server/letter-email.ts).
  return letterEmail({
    to: claimed.to,
    subject: read(`ageCheckEmail.${subjects[claimed.kind]}`),
    language,
    lines: linesFor(claimed).map((line) => read(`ageCheckEmail.${line}`)),
    signOff: read('signOff'),
    pasteLabel: read('pasteLink'),
    brand: letterBrand({ ...names, supportEmail: options.sender.email, siteUrl }),
  });
}

/**
 * Sends one email and marks it right away, so a run that stops halfway never sends it twice.
 *
 * @returns true when it left
 */
async function sendOne(
  claimed: ClaimedAgeCheckEmail,
  siteUrl: string,
  options: AgeCheckEmailOptions,
): Promise<boolean> {
  try {
    await options.sendEmail(await ageCheckEmail(options, claimed, siteUrl), options.sender);
  } catch {
    // It stays due and is tried again on the next run.
    return false;
  }
  await callDatabase(
    'age_check_email_mark_sent',
    { worker_key: options.workerKey, target_user_id: claimed.id, kind: claimed.kind },
    options,
  );
  return true;
}

/**
 * Answers POST /api/age-check-emails.
 *
 * @param request - the call from run_age_check_email_worker(), "Authorization: Bearer <worker key>"
 * @param options - the database, the key, the sender and how to send
 * @returns 200 with { sent, failed }; 401 for a wrong key; 503 when the key isn't set or the
 *   database can't be reached
 * Errors: none thrown; nothing is logged (CLAUDE.md rule 12).
 */
export async function handleAgeCheckEmails(
  request: Request,
  options: AgeCheckEmailOptions,
): Promise<Response> {
  // Step 1: only the database's own call, with the worker key.
  const workerKey = options.workerKey ?? '';
  if (workerKey === '') return jsonAnswer({ error: 'not_set_up' }, 503);
  const given = (request.headers.get('Authorization') ?? '').replace(/^Bearer\s+/i, '');
  if (given !== workerKey) return jsonAnswer({ error: 'not_allowed' }, 401);
  // Step 2: the emails that are due.
  const claim = await callDatabase(
    'age_check_email_claim',
    { worker_key: workerKey, batch_size: 50 },
    options,
  );
  if (claim === null || !claim.ok) return jsonAnswer({ error: 'unavailable' }, 503);
  const claimedEmails = (await claim.json()) as ClaimedAgeCheckEmail[];
  // Step 3: send them one after the other, carrying on past a failure.
  const siteUrl = new URL(request.url).origin;
  let sent = 0;
  for (const claimed of claimedEmails) {
    if (await sendOne(claimed, siteUrl, options)) sent += 1;
  }
  return jsonAnswer({ sent, failed: claimedEmails.length - sent }, 200);
}
