/**
 * Sends to Android through Firebase Cloud Messaging only, without Analytics (story S1-E16-42a;
 * Vera, part 2). Normal priority, so nothing breaks through Do Not Disturb (Nora).
 * Who calls it: server/push-notifications.ts. What it calls: Google's token and send addresses.
 */
import { signToken } from './jwt';
import type { PhonePayload, SendOutcome, SendToPhone } from './types';

/** The parts of the Google service account file (FCM_SERVICE_ACCOUNT) that sending needs. */
export interface GoogleAccount {
  project_id: string;
  client_email: string;
  private_key: string;
}

const tokenAddress = 'https://oauth2.googleapis.com/token';

/** Trades a signed token for Google's access token. */
async function accessToken(account: GoogleAccount): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const assertion = await signToken(
    'RS256',
    {},
    {
      iss: account.client_email,
      scope: 'https://www.googleapis.com/auth/firebase.messaging',
      aud: tokenAddress,
      iat: now,
      exp: now + 3600,
    },
    account.private_key,
  );
  const response = await fetch(tokenAddress, {
    method: 'POST',
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion,
    }),
  });
  const body = (await response.json()) as { access_token?: string };
  if (!response.ok || body.access_token === undefined) throw new Error('Google refused the key.');
  return body.access_token;
}

/** Google's answer as an outcome: UNREGISTERED (404) means the address is gone. */
async function outcomeOf(response: Response): Promise<SendOutcome> {
  if (response.ok) return 'sent';
  const body = (await response.json().catch(() => null)) as {
    error?: { details?: { errorCode?: string }[] };
  } | null;
  const codes = body?.error?.details?.map((detail) => detail.errorCode) ?? [];
  return codes.includes('UNREGISTERED') ? 'dead' : 'failed';
}

/** How long Google may keep the message, in whole seconds. */
function secondsLeft(expiresAt: string): number {
  return Math.max(0, Math.floor((Date.parse(expiresAt) - Date.now()) / 1000));
}

/** The message Google carries: only the short text, the kind and the notification's ID. */
function bodyOf(address: string, payload: PhonePayload): string {
  return JSON.stringify({
    message: {
      token: address,
      notification: { body: payload.text },
      data: { kind: payload.kind, notification_id: payload.notificationId },
      android: { priority: 'NORMAL', ttl: `${secondsLeft(payload.expiresAt)}s` },
    },
  });
}

/**
 * A sender for Android. One access token serves every phone of one run.
 *
 * @param account - the Google service account
 * @returns the sender. It answers 'failed' when Google can't be reached or refuses the key
 */
export function androidSender(account: GoogleAccount): SendToPhone {
  let token: Promise<string> | null = null;
  return async (address, payload) => {
    try {
      token ??= accessToken(account);
      const response = await fetch(
        `https://fcm.googleapis.com/v1/projects/${account.project_id}/messages:send`,
        {
          method: 'POST',
          headers: {
            authorization: `Bearer ${await token}`,
            'content-type': 'application/json',
          },
          body: bodyOf(address, payload),
        },
      );
      return await outcomeOf(response);
    } catch {
      return 'failed';
    }
  };
}
