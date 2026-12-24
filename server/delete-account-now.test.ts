/**
 * Unit tests for Delete now, server side (story S1-E13-16).
 * Who runs it: `npm test`. The database is a fake fetch and the emails are collected, so these tests
 * check our server's own rules: the person's own sign-in decides, one email goes to the address the
 * account had, in its language, a failed email is tried once more and said honestly, and the
 * database's refusals are passed on. The deletion itself is in pgTAP test 647.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import type { OutgoingEmail } from './contact';
import { handleDeleteAccountNow } from './delete-account-now';

/** What the database answers after a deletion. */
const goodbye = { email: 'lia@example.com', language: 'en', handle: 'lia.writes' };

/**
 * The handler's options, with every email collected instead of sent.
 *
 * @param sent - where the emails go
 * @param failures - how many tries fail first
 */
function makeOptions(sent: OutgoingEmail[], failures = 0) {
  let left = failures;
  return {
    supabaseUrl: 'http://db',
    anonKey: 'anon',
    sender: { name: 'Here', email: 'hello@example.com' },
    productName: 'Here',
    companyName: 'Company',
    sendEmail: (email: OutgoingEmail) => {
      if (left > 0) {
        left -= 1;
        return Promise.reject(new Error('no'));
      }
      sent.push(email);
      return Promise.resolve();
    },
    readOverrides: () => Promise.resolve(new Map<string, string>()),
  };
}

/** A fake database with one answer; returns the calls it got. */
function fakeDatabase(body: unknown, status = 200) {
  const calls: { address: string; auth: string }[] = [];
  vi.stubGlobal(
    'fetch',
    vi.fn((address: string, init?: RequestInit) => {
      const headers = init?.headers as Record<string, string>;
      calls.push({ address, auth: headers.Authorization ?? '' });
      return Promise.resolve(Response.json(body, { status }));
    }),
  );
  return calls;
}

/** A POST with the person's sign-in. */
function post(token: string | null = 'x.member.y'): Request {
  const headers: Record<string, string> =
    token === null ? {} : { Authorization: `Bearer ${token}` };
  return new Request('http://localhost/api/delete-account-now', { method: 'POST', headers });
}

afterEach(() => vi.unstubAllGlobals());

describe('Delete now on the server', () => {
  it('deletes as the person and emails the address the account had', async () => {
    const calls = fakeDatabase(goodbye);
    const sent: OutgoingEmail[] = [];
    const response = await handleDeleteAccountNow(post(), makeOptions(sent));
    expect(response.status).toBe(200);
    expect(await response.json()).toEqual({ emailSent: true });
    expect(calls).toEqual([
      { address: 'http://db/rest/v1/rpc/delete_my_account_now', auth: 'Bearer x.member.y' },
    ]);
    expect(sent).toHaveLength(1);
    expect(sent[0]?.to).toBe('lia@example.com');
    expect(sent[0]?.subject).toBe('The Here account is deleted');
    expect(sent[0]?.text).toContain('lia.writes');
    expect(sent[0]?.text).not.toContain('{{');
  });

  it('writes in the language of the account, and without a username when there was none', async () => {
    fakeDatabase({ ...goodbye, language: 'ro', handle: null });
    const sent: OutgoingEmail[] = [];
    await handleDeleteAccountNow(post(), makeOptions(sent));
    expect(sent[0]?.subject).toBe('Contul Here e șters');
    expect(sent[0]?.text).toContain('Contul Here al acestei adrese de email');
  });

  it('tries the email twice, then says that none left', async () => {
    fakeDatabase(goodbye);
    const sent: OutgoingEmail[] = [];
    const second = await handleDeleteAccountNow(post(), makeOptions(sent, 1));
    expect(await second.json()).toEqual({ emailSent: true });
    const never = await handleDeleteAccountNow(post(), makeOptions(sent, 2));
    expect(never.status).toBe(200);
    expect(await never.json()).toEqual({ emailSent: false });
  });

  it('passes the refusals on and sends nothing', async () => {
    const sent: OutgoingEmail[] = [];
    for (const [hint, status] of [
      ['sign_in_again', 409],
      ['staff_account', 403],
      ['switched_off', 403],
      ['signed_out', 401],
    ] as const) {
      fakeDatabase({ hint }, 400);
      const response = await handleDeleteAccountNow(post(), makeOptions(sent));
      expect(response.status).toBe(status);
      expect(await response.json()).toEqual({ error: hint });
    }
    fakeDatabase({}, 500);
    expect((await handleDeleteAccountNow(post(), makeOptions(sent))).status).toBe(503);
    expect(sent).toEqual([]);
  });

  it('asks nothing of the database without a sign-in or for another method', async () => {
    const calls = fakeDatabase(goodbye);
    expect((await handleDeleteAccountNow(post(null), makeOptions([]))).status).toBe(401);
    const get = new Request('http://localhost/api/delete-account-now');
    expect((await handleDeleteAccountNow(get, makeOptions([]))).status).toBe(405);
    expect(calls).toEqual([]);
  });
});
