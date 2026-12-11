/**
 * Unit tests for proof of age's parent or guardian link (DIDIT-1b, board H20b).
 * Who runs it: `npm test`. The database is a fake fetch, so these tests check the server's own
 * rules: a sign-in and a valid address are needed, only the token's hash reaches the database
 * (signed with the age check secret), the link goes to the parent or guardian after "#", the email
 * calls the member by the name the database gives (pen name or @username) and asks for whole
 * documents, the database's refusals come back as the screen's reasons, and nothing is sent without
 * the secret. What the database does with it is pgTAP test 502. Addresses are made-up examples.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import { handleAgeProof, type AgeProofOptions } from './age-proof';
import type { OutgoingEmail } from './contact';
import { hmacHex } from './signup-context';

/** A sign-in token whose payload names the user; the fake database never checks the rest. */
const userId = '00000000-0000-4000-8000-000000000002';
const accessToken = `header.${btoa(JSON.stringify({ sub: userId }))}.signature`;

/** What the fake database was sent. */
interface StoredCall {
  guardian_email: string;
  language: string;
  token_hash: string;
  signature: string;
}

/** A fake database that answers begin_guardian_age_proof() with a status and body. */
function fakeDatabase(status: number, body: unknown): StoredCall[] {
  const calls: StoredCall[] = [];
  vi.stubGlobal(
    'fetch',
    vi.fn(async (_url: string, init: RequestInit) => {
      calls.push(JSON.parse(String(init.body)) as StoredCall);
      return new Response(JSON.stringify(body), { status });
    }),
  );
  return calls;
}

/** The options, with a recorder instead of a real sender. */
/** Pass null for a server without the secret. */
function options(sent: OutgoingEmail[], secret: string | null = 'test-secret') {
  const handlerOptions: AgeProofOptions = {
    supabaseUrl: 'http://database.test',
    anonKey: 'anon',
    secret: secret ?? undefined,
    sender: { name: 'Example', email: 'hello@example.test' },
    productName: 'Example',
    companyName: 'Company',
    sendEmail: async (email) => {
      sent.push(email);
    },
    readOverrides: () => Promise.resolve(new Map()),
  };
  return handlerOptions;
}

/** A request for a link. */
function linkRequest(body: unknown, token: string | null = accessToken): Request {
  const headers: Record<string, string> = { 'Content-Type': 'application/json' };
  if (token !== null) headers.Authorization = `Bearer ${token}`;
  return new Request('https://site.test/api/age-proof/guardian-link', {
    method: 'POST',
    headers,
    body: JSON.stringify(body),
  });
}

const goodBody = { guardianEmail: 'R.Parent@Example.test', language: 'en' };
const storedLink = {
  outcome: 'ok',
  handle: 'maya.reads',
  display_name: '@maya.reads',
  expires_at: '2026-12-25T10:00:00Z',
};

afterEach(() => vi.unstubAllGlobals());

describe('the parent or guardian link', () => {
  it('stores a signed hash and emails the link to the parent or guardian', async () => {
    const calls = fakeDatabase(200, storedLink);
    const sent: OutgoingEmail[] = [];
    const response = await handleAgeProof(linkRequest(goodBody), options(sent));
    expect(response.status).toBe(200);
    expect(await response.json()).toEqual({ sent: true, expiresAt: storedLink.expires_at });
    const call = calls[0];
    expect(call?.guardian_email).toBe('r.parent@example.test');
    expect(call?.signature).toBe(
      await hmacHex(
        `guardian|${userId}|r.parent@example.test|en|${call?.token_hash ?? ''}`,
        'test-secret',
      ),
    );
    expect(sent[0]?.to).toBe('r.parent@example.test');
    expect(sent[0]?.text).toMatch(/https:\/\/site\.test\/age-check\/guardian#[A-Za-z0-9_-]{40,}/);
  });

  it('calls the member by the name the database gives, never anything else', async () => {
    fakeDatabase(200, storedLink);
    const sent: OutgoingEmail[] = [];
    await handleAgeProof(linkRequest(goodBody), options(sent));
    expect(sent[0]?.subject).toBe('@maya.reads asks you to confirm their age on Example');
    expect(sent[0]?.text).toContain('@maya.reads gave your email');
  });

  it('asks for both documents whole, with nothing covered', async () => {
    fakeDatabase(200, storedLink);
    const sent: OutgoingEmail[] = [];
    await handleAgeProof(linkRequest({ ...goodBody, language: 'ro' }), options(sent));
    expect(sent[0]?.text).toContain('fără nimic acoperit');
    expect(sent[0]?.text).not.toContain('{{');
  });

  it('refuses a request without a sign-in', async () => {
    fakeDatabase(200, storedLink);
    const response = await handleAgeProof(linkRequest(goodBody, null), options([]));
    expect(response.status).toBe(401);
  });

  it('refuses something that isn’t an email address', async () => {
    fakeDatabase(200, storedLink);
    const response = await handleAgeProof(
      linkRequest({ guardianEmail: 'not an address', language: 'en' }),
      options([]),
    );
    expect(response.status).toBe(400);
  });

  it('passes on the database’s refusal of the account’s own email, sending nothing', async () => {
    fakeDatabase(400, { code: '23514', hint: 'own_email' });
    const sent: OutgoingEmail[] = [];
    const response = await handleAgeProof(linkRequest(goodBody), options(sent));
    expect(response.status).toBe(422);
    expect(await response.json()).toEqual({ error: 'own_email' });
    expect(sent).toHaveLength(0);
  });

  it('says so when a second link is asked for within a minute', async () => {
    fakeDatabase(400, { code: '23514', hint: 'too_soon' });
    const response = await handleAgeProof(linkRequest(goodBody), options([]));
    expect(response.status).toBe(429);
  });

  it('answers 503 without the secret and 404 for any other address', async () => {
    fakeDatabase(200, storedLink);
    const withoutSecret = await handleAgeProof(linkRequest(goodBody), options([], null));
    const unknown = await handleAgeProof(
      new Request('https://site.test/api/age-proof/other', { method: 'POST' }),
      options([]),
    );
    expect(withoutSecret.status).toBe(503);
    expect(unknown.status).toBe(404);
  });
});
