/**
 * Sends to iPhone and iPad straight to Apple, never through Google (story S1-E16-42a; Vera, part 2).
 * Normal priority (apns-priority 5), so nothing breaks through Focus (Nora).
 * Who calls it: server/push-notifications.ts. What it calls: api.push.apple.com.
 */
import { signToken } from './jwt';
import type { PhonePayload, SendOutcome, SendToPhone } from './types';

/** The Apple key (.p8 file) and its identifiers, from Cloudflare's secrets. */
export interface AppleKeys {
  key: string;
  keyId: string;
  teamId: string;
  /** The app's bundle ID, which Apple calls the topic. */
  topic: string;
  /** Left out: production. */
  host?: string;
}

/** Apple refuses a new token more often than every 20 minutes, and takes one for an hour. */
const tokenLifetimeMs = 40 * 60 * 1000;

/** The last token made, kept between runs (Quinn, 2 Jan 2027). */
let kept: { keyId: string; madeAt: number; token: Promise<string> } | null = null;

/** The kept token, or a new one after 40 minutes. */
function appleToken(keys: AppleKeys): Promise<string> {
  const now = Date.now();
  if (kept === null || kept.keyId !== keys.keyId || now - kept.madeAt >= tokenLifetimeMs) {
    const claims = { iss: keys.teamId, iat: Math.floor(now / 1000) };
    const token = signToken('ES256', { kid: keys.keyId }, claims, keys.key);
    kept = { keyId: keys.keyId, madeAt: now, token };
    // A key that can't be read must not stay kept.
    token.catch(() => (kept = null));
  }
  return kept.token;
}

/** Apple's answer as an outcome: 410, or a token it calls bad, means the address is gone. */
async function outcomeOf(response: Response): Promise<SendOutcome> {
  if (response.ok) return 'sent';
  if (response.status === 410) return 'dead';
  if (response.status !== 400) return 'failed';
  const body = (await response.json().catch(() => null)) as { reason?: string } | null;
  return body?.reason === 'BadDeviceToken' || body?.reason === 'Unregistered' ? 'dead' : 'failed';
}

/** The body Apple shows: only the short text, the kind and the notification's ID. */
function bodyOf(payload: PhonePayload): string {
  return JSON.stringify({
    aps: { alert: { body: payload.text } },
    kind: payload.kind,
    notification_id: payload.notificationId,
  });
}

/**
 * A sender for Apple.
 *
 * @param keys - the Apple key and identifiers
 * @returns the sender. It answers 'failed' when Apple can't be reached or the key can't be read
 */
export function appleSender(keys: AppleKeys): SendToPhone {
  return async (address, payload) => {
    try {
      const host = keys.host ?? 'https://api.push.apple.com';
      const response = await fetch(`${host}/3/device/${encodeURIComponent(address)}`, {
        method: 'POST',
        headers: {
          authorization: `bearer ${await appleToken(keys)}`,
          'apns-topic': keys.topic,
          'apns-push-type': 'alert',
          'apns-priority': '5',
          'apns-expiration': String(Math.floor(Date.parse(payload.expiresAt) / 1000)),
        },
        body: bodyOf(payload),
      });
      return await outcomeOf(response);
    } catch {
      return 'failed';
    }
  };
}
