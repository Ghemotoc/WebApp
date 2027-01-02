/**
 * The phone notifications: a new chapter or a finished story (story S1-E16-42a).
 *
 * Why it runs like this: like the notification emails, Cloudflare Pages has no scheduler, so the
 * database wakes us. pg_cron runs run_push_worker() every 5 minutes; when something is due it calls
 * POST /api/push-notifications with the worker key. Nothing goes out while the flag
 * phone_notifications is off, and push_worker_claim() checks everything again at this moment
 * (follows, blocks, age, country, quiet hours, sign-out, Adult).
 *
 * What it does, in order:
 * 1. refuses any call without the worker key;
 * 2. claims the due messages (push_worker_claim());
 * 3. writes the one short line in the recipient's language (email.json "phoneNotifications.*", with
 *    the admins' wording), with no title, ever (Vera);
 * 4. sends to Apple or Google and reports sent, failed and dead addresses (push_worker_finish()).
 * Never logged: addresses, keys, texts or answers (CLAUDE.md rule 12).
 * Who calls it: functions/api/push-notifications.ts on Cloudflare.
 */
import { emailWordsFor, type EmailReaderOptions } from './email-reader';
import type {
  PhoneMessage,
  PhonePayload,
  SendOutcome,
  SendToPhone,
} from './push-notifications/types';

export type { PhoneMessage } from './push-notifications/types';

/** What the handler needs from its surroundings. */
export interface PushOptions extends EmailReaderOptions {
  supabaseUrl: string;
  anonKey: string;
  /** EMAIL_WORKER_KEY, the same key as the emails; without it nothing is sent (503). */
  workerKey: string | undefined;
  /** Left out when the keys aren't set: those phones count as failed and are tried again. */
  sendToApple?: SendToPhone;
  sendToAndroid?: SendToPhone;
}

/** The line's text key for each kind of message. */
const lineKeys: Record<PhoneMessage['kind'], string> = {
  new_chapter: 'phoneNotifications.newChapter',
  story_completed: 'phoneNotifications.storyCompleted',
  several: 'phoneNotifications.several',
};

/** What the run did, to report to the database. */
interface Report {
  sentIds: string[];
  failedIds: string[];
  deadAddressIds: string[];
}

/** Calls one of the sender's database functions; null when the database can't be reached. */
async function callDatabase(
  name: string,
  body: Record<string, unknown>,
  options: PushOptions,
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

/** The payload of one message in its recipient's language. */
export async function payloadFor(
  message: PhoneMessage,
  options: PushOptions,
): Promise<PhonePayload> {
  const { read } = await emailWordsFor(message.language, options);
  const text = read(lineKeys[message.kind], { name: message.writer_name ?? '' });
  return {
    text,
    kind: message.kind,
    notificationId: message.notification_id,
    expiresAt: message.expires_at,
  };
}

/** Sends one message to each phone of the recipient and notes what happened. */
async function sendOne(message: PhoneMessage, options: PushOptions, report: Report): Promise<void> {
  const payload = await payloadFor(message, options);
  const outcomes: SendOutcome[] = [];
  for (const phone of message.phones) {
    const send = phone.platform === 'ios' ? options.sendToApple : options.sendToAndroid;
    const outcome = send === undefined ? 'failed' : await send(phone.address, payload);
    if (outcome === 'dead') report.deadAddressIds.push(phone.id);
    outcomes.push(outcome);
  }
  // One phone is enough for "sent"; otherwise it failed, and the database tries again while a
  // phone is left to try.
  const reached = outcomes.includes('sent');
  (reached ? report.sentIds : report.failedIds).push(...message.outbox_ids);
}

/** A JSON answer that is never kept by a cache. */
function json(body: unknown, status: number): Response {
  return Response.json(body, { status, headers: { 'Cache-Control': 'no-store' } });
}

/** Why a call is refused, or null when it is the database's own call. */
function refusalFor(request: Request, workerKey: string): Response | null {
  if (request.method !== 'POST') return json({ error: 'post_only' }, 405);
  if (workerKey === '') return json({ error: 'not_set_up' }, 503);
  const given = (request.headers.get('Authorization') ?? '').replace(/^Bearer\s+/i, '');
  return given === workerKey ? null : json({ error: 'not_allowed' }, 401);
}

/**
 * Answers POST /api/push-notifications.
 *
 * @param request - the call from run_push_worker(), with "Authorization: Bearer <worker key>"
 * @param options - the database, the key, the senders and the names
 * @returns 200 with { sent, failed }; 401 for a wrong key; 405 for anything but POST; 503 when the
 *   key isn't set or the database can't be reached
 * Errors: none thrown; nothing is logged.
 */
export async function handlePushNotifications(
  request: Request,
  options: PushOptions,
): Promise<Response> {
  // Step 1: only the database's own call, with the worker key.
  const refusal = refusalFor(request, options.workerKey ?? '');
  if (refusal !== null) return refusal;
  const workerKey = options.workerKey ?? '';
  // Step 2: what is due, already checked by the database.
  const claim = await callDatabase(
    'push_worker_claim',
    { worker_key: workerKey, batch_size: 50 },
    options,
  );
  if (claim === null || !claim.ok) return json({ error: 'unavailable' }, 503);
  const messages = (await claim.json()) as PhoneMessage[];
  // Step 3: send, then report, so a failed one is tried again later.
  const report: Report = { sentIds: [], failedIds: [], deadAddressIds: [] };
  for (const message of messages) await sendOne(message, options, report);
  const finished = await callDatabase(
    'push_worker_finish',
    {
      worker_key: workerKey,
      sent_ids: report.sentIds,
      failed_ids: report.failedIds,
      dead_address_ids: report.deadAddressIds,
    },
    options,
  );
  if (finished === null || !finished.ok) return json({ error: 'unavailable' }, 503);
  return json({ sent: report.sentIds.length, failed: report.failedIds.length }, 200);
}
