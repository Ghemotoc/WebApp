/**
 * Unit tests for the opening emails of "Tell me when you open here" (bundle G5, part a; story
 * S1-E2-10): the email, the worker's key and the marking. Joining the list ended on 30 Nov 2026,
 * when sign-up opened to every country (MARKETS-3).
 * The database is faked with a stubbed fetch; nothing leaves the machine.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import { handleOpeningEmails, openingEmail, type OpeningEmailOptions } from './opening-list';

const sender = { name: 'App', email: 'hello@example.test' };

afterEach(() => {
  vi.unstubAllGlobals();
});

describe('the opening emails', () => {
  /** The worker's options with a recording sender. */
  function workerOptions(changes: Partial<OpeningEmailOptions> = {}) {
    const sent: { to: string; subject: string; text: string }[] = [];
    const worker: OpeningEmailOptions = {
      supabaseUrl: 'https://db.test',
      anonKey: 'anon',
      sender,
      productName: 'App',
      companyName: 'Company',
      readOverrides: () => Promise.resolve(new Map()),
      workerKey: 'key',
      sendEmail: (email) => {
        sent.push(email);
        return Promise.resolve();
      },
      ...changes,
    };
    return { worker, sent };
  }

  it('writes "open in <country>" with a link to sign up, in the person\'s language', async () => {
    const email = await openingEmail(
      workerOptions().worker,
      { id: 'a', to: 'reader@example.test', country_code: 'FR', language: 'ro' },
      'https://site.test',
    );
    expect(email.subject).toContain('Franța');
    expect(email.text).toContain('https://site.test/sign-up');
  });

  it('refuses a call without the worker key', async () => {
    const request = new Request('https://site.test/api/opening-emails', { method: 'POST' });
    const response = await handleOpeningEmails(request, workerOptions().worker);
    expect(response.status).toBe(401);
  });

  it('sends what it claimed and marks what left', async () => {
    const calls: string[] = [];
    vi.stubGlobal('fetch', (url: string) => {
      calls.push(url);
      if (url.endsWith('opening_email_worker_claim')) {
        return Promise.resolve(
          Response.json([
            { id: 'a', to: 'reader@example.test', country_code: 'FR', language: 'en' },
          ]),
        );
      }
      return Promise.resolve(Response.json(1));
    });
    const { worker, sent } = workerOptions();
    const request = new Request('https://site.test/api/opening-emails', {
      method: 'POST',
      headers: { Authorization: 'Bearer key' },
    });
    const response = await handleOpeningEmails(request, worker);
    expect(await response.json()).toEqual({ sent: 1, failed: 0 });
    expect(sent[0]?.subject).toContain('France');
    expect(calls.at(-1)).toContain('opening_email_worker_mark_sent');
  });
});
