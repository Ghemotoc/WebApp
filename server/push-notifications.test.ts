/**
 * Unit tests for the phone notification sender (story S1-E16-42a).
 * Who runs it: `npm test`. The database is a fake fetch and Apple and Google are fakes, so these
 * tests check the sender's own rules: the worker key is needed, the line is in the person's
 * language with no title, only the text, the kind and the notification's ID leave, a dead address
 * is reported, and a failed one is tried again. What the database hands out is pgTAP test 768.
 * Names and addresses are made-up examples; the keys are made during the test.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import { appleSender } from './push-notifications/apns';
import { androidSender } from './push-notifications/fcm';
import { handlePushNotifications, payloadFor, type PhoneMessage } from './push-notifications';
import type { SendOutcome } from './push-notifications/types';

const options = {
  supabaseUrl: 'http://database.test',
  anonKey: 'anon',
  workerKey: 'worker-key',
  productName: 'Ghemo',
  companyName: 'Company',
  supportEmail: 'help@example.test',
};

const message: PhoneMessage = {
  outbox_ids: ['row-1'],
  language: 'en',
  kind: 'new_chapter',
  notification_id: 'note-1',
  writer_name: 'Lia Scrie',
  expires_at: '2030-01-01T10:00:00Z',
  phones: [
    { id: 'iphone', address: 'apple-address', platform: 'ios' },
    { id: 'droid', address: 'google-address', platform: 'android' },
  ],
};

/** A request as run_push_worker() sends it. */
function wake(key = 'worker-key'): Request {
  return new Request('https://site.test/api/push-notifications', {
    method: 'POST',
    headers: { Authorization: `Bearer ${key}` },
  });
}

/** Fakes the database: the claim answers the messages, finish records what it was told. */
function fakeDatabase(messages: PhoneMessage[]) {
  const finished: Record<string, unknown>[] = [];
  vi.stubGlobal('fetch', (url: string, init: RequestInit) => {
    if (url.endsWith('push_worker_claim')) return Promise.resolve(Response.json(messages));
    finished.push(JSON.parse(String(init.body)) as Record<string, unknown>);
    return Promise.resolve(new Response(null, { status: 204 }));
  });
  return finished;
}

afterEach(() => vi.unstubAllGlobals());

describe('the phone notification sender', () => {
  it('refuses a wrong key and anything but POST', async () => {
    expect((await handlePushNotifications(wake('wrong'), options)).status).toBe(401);
    const get = new Request('https://site.test/api/push-notifications');
    expect((await handlePushNotifications(get, options)).status).toBe(405);
  });

  it('writes the line in the language, with the writer and no title', async () => {
    fakeDatabase([]);
    const payload = await payloadFor(message, options);
    expect(payload).toEqual({
      text: 'Lia Scrie published a new chapter.',
      kind: 'new_chapter',
      notificationId: 'note-1',
      expiresAt: '2030-01-01T10:00:00Z',
    });
    const several = await payloadFor(
      { ...message, kind: 'several', writer_name: null, language: 'sv' },
      options,
    );
    expect(several.text).toBe('Det finns nya kapitel att läsa.');
  });

  it('reports a dead address and counts one reached phone as sent', async () => {
    const finished = fakeDatabase([message]);
    const answer = await handlePushNotifications(wake(), {
      ...options,
      sendToApple: () => Promise.resolve<SendOutcome>('dead'),
      sendToAndroid: () => Promise.resolve<SendOutcome>('sent'),
    });
    expect(await answer.json()).toEqual({ sent: 1, failed: 0 });
    expect(finished[0]).toMatchObject({ sent_ids: ['row-1'], dead_address_ids: ['iphone'] });
  });

  it('keeps a row for another try when no phone could be reached', async () => {
    const finished = fakeDatabase([message]);
    await handlePushNotifications(wake(), options);
    expect(finished[0]).toMatchObject({ sent_ids: [], failed_ids: ['row-1'] });
  });
});

/** A new private key as PEM, as Cloudflare would hold it. */
async function testKey(algorithm: RsaHashedKeyGenParams | EcKeyGenParams): Promise<string> {
  const pair = (await crypto.subtle.generateKey(algorithm, true, [
    'sign',
    'verify',
  ])) as CryptoKeyPair;
  const bytes = new Uint8Array(
    (await crypto.subtle.exportKey('pkcs8', pair.privateKey)) as ArrayBuffer,
  );
  let binary = '';
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return `-----BEGIN PRIVATE KEY-----\n${btoa(binary)}\n-----END PRIVATE KEY-----`;
}

const payload = {
  text: 'X published a new chapter.',
  kind: 'new_chapter' as const,
  notificationId: 'n',
  expiresAt: '2030-01-01T10:00:00Z',
};

describe('Apple and Google', () => {
  it('sends to Apple with normal priority and reads 410 as a dead address', async () => {
    const key = await testKey({ name: 'ECDSA', namedCurve: 'P-256' });
    const calls: RequestInit[] = [];
    vi.stubGlobal('fetch', (_url: string, init: RequestInit) => {
      calls.push(init);
      return Promise.resolve(new Response(null, { status: calls.length === 1 ? 200 : 410 }));
    });
    const send = appleSender({ key, keyId: 'K', teamId: 'T', topic: 'com.example.app' });
    expect(await send('abc', payload)).toBe('sent');
    expect(await send('abc', payload)).toBe('dead');
    expect(calls[0]?.headers).toMatchObject({
      'apns-priority': '5',
      'apns-push-type': 'alert',
      'apns-expiration': String(Date.parse(payload.expiresAt) / 1000),
    });
    expect(JSON.parse(String(calls[0]?.body))).toEqual({
      aps: { alert: { body: payload.text } },
      kind: 'new_chapter',
      notification_id: 'n',
    });
  });

  it('sends to Google with normal priority and reads UNREGISTERED as a dead address', async () => {
    const privateKey = await testKey({
      name: 'RSASSA-PKCS1-v1_5',
      hash: 'SHA-256',
      modulusLength: 2048,
      publicExponent: new Uint8Array([1, 0, 1]),
    });
    const bodies: string[] = [];
    vi.stubGlobal('fetch', (url: string, init: RequestInit) => {
      if (url.includes('oauth2')) return Promise.resolve(Response.json({ access_token: 'a' }));
      bodies.push(String(init.body));
      const gone = { error: { details: [{ errorCode: 'UNREGISTERED' }] } };
      return Promise.resolve(
        bodies.length === 1 ? Response.json({}) : Response.json(gone, { status: 404 }),
      );
    });
    const send = androidSender({
      project_id: 'p',
      client_email: 'x@y.test',
      private_key: privateKey,
    });
    expect(await send('abc', payload)).toBe('sent');
    expect(await send('abc', payload)).toBe('dead');
    expect(JSON.parse(bodies[0] ?? '')).toMatchObject({
      message: { android: { priority: 'NORMAL' }, data: { notification_id: 'n' } },
    });
    expect(JSON.parse(bodies[0] ?? '')).toMatchObject({
      message: { android: { ttl: expect.stringMatching(/^[1-9][0-9]+s$/) as unknown } },
    });
  });
});
