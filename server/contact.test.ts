/**
 * Unit tests for the Contact us handler (story S1-E14-04), and saving each message as a support
 * ticket (story S1-E11-13; bundle ADMIN-2h1).
 * Who runs it: `npm test`. Each test reads as a sentence about one message.
 * The product name and addresses here are made-up examples: real brand values live only in
 * src/config/brand.ts (CLAUDE.md, names and domains are settings).
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import { contactRequestSchema } from '../src/schemas/contact';

import {
  handleContact,
  makeContactReference,
  messageForStaff,
  saveContactTicket,
  staffEmail,
  type OutgoingEmail,
} from './contact';

const now = new Date('2026-10-23T12:00:00Z');
const digits = () => '0482';

/** A request with the given JSON body, as the form sends it. */
function postJson(body: unknown): Request {
  return new Request('http://localhost/api/contact', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(body),
  });
}

/** Collects the emails instead of sending them. */
function recorder() {
  const sent: { email: OutgoingEmail; fromName: string }[] = [];
  return {
    sent,
    sendEmail: async (email: OutgoingEmail, from: { name: string }) => {
      sent.push({ email, fromName: from.name });
    },
  };
}

const message = {
  topic: 'account',
  message: 'I can’t change my pen name.',
  email: 'lia@example.com',
  language: 'ro',
  handle: 'adult_writer',
  userId: '00000000-0000-4000-8000-000000000001',
};

describe('the reference', () => {
  it('is C-<year>-<four digits>', () => {
    expect(makeContactReference(now, digits)).toBe('C-2026-0482');
  });
});

describe('the staff email', () => {
  it('names the topic in the subject, the username and user ID in the body, and replies to the sender', () => {
    const email = staffEmail(
      { ...message, topic: 'account', language: 'ro' },
      'C-2026-0482',
      'hello@example.test',
    );
    expect(email.to).toBe('hello@example.test');
    expect(email.replyTo).toBe('lia@example.com');
    expect(email.subject).toBe('[C-2026-0482] Account problem');
    expect(email.text).toContain('@adult_writer (user ID 00000000-0000-4000-8000-000000000001)');
    expect(email.text).toContain('I can’t change my pen name.');
    expect(email.text).not.toMatch(/birth|age check/i);
  });

  it('says "not signed in" for a visitor', () => {
    const visitor = {
      topic: 'question',
      message: 'Hi',
      email: 'lia@example.com',
      language: 'en',
    } as const;
    expect(staffEmail(visitor, 'C-2026-0001', 'x@y.test').text).toContain(
      'lia@example.com (not signed in)',
    );
  });
});

describe('handleContact', () => {
  it('emails only our own inbox when the message can’t be saved, because it can’t be counted either (S1-E10-19)', async () => {
    const mail = recorder();
    const response = await handleContact(postJson(message), {
      supportEmail: 'hello@example.test',
      productName: 'Example Stories',
      sendEmail: mail.sendEmail,
      randomDigits: digits,
      now,
    });
    expect(response.status).toBe(200);
    expect(await response.json()).toEqual({ reference: 'C-2026-0482', acknowledged: false });
    expect(mail.sent.map((one) => one.email.to)).toEqual(['hello@example.test']);
  });

  it('refuses a message that fails the schema with 400 and sends nothing', async () => {
    const mail = recorder();
    const response = await handleContact(postJson({ ...message, email: 'not-an-email' }), {
      supportEmail: 'x@y.test',
      productName: 'Example Stories',
      sendEmail: mail.sendEmail,
    });
    expect(response.status).toBe(400);
    expect(mail.sent).toHaveLength(0);
  });

  it('gives a bot that filled the hidden field a reference and sends nothing', async () => {
    const mail = recorder();
    const response = await handleContact(postJson({ ...message, website: 'http://spam.example' }), {
      supportEmail: 'x@y.test',
      productName: 'Example Stories',
      sendEmail: mail.sendEmail,
      randomDigits: digits,
      now,
    });
    expect(response.status).toBe(200);
    expect(mail.sent).toHaveLength(0);
  });

  it('answers 502 when the email service fails, so the form can say so', async () => {
    const response = await handleContact(postJson(message), {
      supportEmail: 'x@y.test',
      productName: 'Example Stories',
      sendEmail: () => Promise.reject(new Error('down')),
    });
    expect(response.status).toBe(502);
  });
});

describe('saving the message as a support ticket (S1-E11-13)', () => {
  const tickets = { supabaseUrl: 'http://db.example.test', anonKey: 'anon', secret: 'test-secret' };

  afterEach(() => {
    vi.unstubAllGlobals();
  });

  it('signs the message, saves it and answers with the ticket number', async () => {
    const fetchMock = vi.fn(async () => new Response('1042', { status: 200 }));
    vi.stubGlobal('fetch', fetchMock);
    const parsed = { ...message, topic: 'account' as const, language: 'ro' as const };
    expect(await saveContactTicket(parsed, tickets, now, 'a'.repeat(64))).toEqual({
      reference: '#1042',
    });
    const call = fetchMock.mock.calls[0] as unknown as [string, RequestInit];
    expect(call[0]).toBe('http://db.example.test/rest/v1/rpc/submit_contact_ticket');
    const body = JSON.parse(String(call[1].body)) as { payload: string; signature: string };
    expect(JSON.parse(body.payload)).toMatchObject({
      topic: 'account',
      sentAt: now.toISOString(),
      senderKey: 'a'.repeat(64),
    });
    expect(body.signature).toMatch(/^[0-9a-f]{64}$/);
  });

  it('saves nothing without the secret', async () => {
    const fetchMock = vi.fn();
    vi.stubGlobal('fetch', fetchMock);
    const parsed = { ...message, topic: 'account' as const, language: 'ro' as const };
    expect(await saveContactTicket(parsed, { ...tickets, secret: '' }, now)).toBe('unsaved');
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it('puts the ticket number in both emails and the answer', async () => {
    vi.stubGlobal(
      'fetch',
      vi.fn(async () => new Response('1042', { status: 200 })),
    );
    const mail = recorder();
    const response = await handleContact(postJson(message), {
      supportEmail: 'hello@example.test',
      productName: 'Example Stories',
      sendEmail: mail.sendEmail,
      tickets,
      now,
    });
    expect(await response.json()).toEqual({ reference: '#1042', acknowledged: true });
    expect(mail.sent[0]?.email.subject).toBe('[#1042] Account problem');
    expect(mail.sent[1]?.email.to).toBe('lia@example.com');
    expect(mail.sent[1]?.email.subject).toContain('Am primit mesajul tău (#1042)');
    expect(mail.sent[1]?.email.text).toContain('în cel mult o lună');
    expect(mail.sent[1]?.fromName).toBe('Example Stories team');
  });

  it('answers 429 past the limit, and saves and sends nothing (S1-E10-19)', async () => {
    vi.stubGlobal(
      'fetch',
      vi.fn(async () => Response.json({ code: '54000', message: 'Too many' }, { status: 500 })),
    );
    const mail = recorder();
    const response = await handleContact(postJson(message), {
      supportEmail: 'hello@example.test',
      productName: 'Example Stories',
      sendEmail: mail.sendEmail,
      tickets,
      now,
    });
    expect(response.status).toBe(429);
    expect(await response.json()).toEqual({ error: 'limited' });
    expect(mail.sent).toHaveLength(0);
  });

  it('still answers when only the sender’s copy fails, and says so', async () => {
    vi.stubGlobal(
      'fetch',
      vi.fn(async () => new Response('1042', { status: 200 })),
    );
    const response = await handleContact(postJson(message), {
      supportEmail: 'hello@example.test',
      productName: 'Example Stories',
      sendEmail: (email) =>
        email.to === 'lia@example.com' ? Promise.reject(new Error('down')) : Promise.resolve(),
      tickets,
      now,
    });
    expect(response.status).toBe(200);
    expect(await response.json()).toEqual({ reference: '#1042', acknowledged: false });
  });

  it('keeps the old reference when the database can’t be reached, so the person is still answered', async () => {
    vi.stubGlobal(
      'fetch',
      vi.fn(async () => Promise.reject(new Error('offline'))),
    );
    const mail = recorder();
    const response = await handleContact(postJson(message), {
      supportEmail: 'hello@example.test',
      productName: 'Example Stories',
      sendEmail: mail.sendEmail,
      tickets,
      randomDigits: digits,
      now,
    });
    expect(await response.json()).toEqual({ reference: 'C-2026-0482', acknowledged: false });
    // Not counted, so the typed address gets nothing (S1-E10-19).
    expect(mail.sent.map((one) => one.email.to)).toEqual(['hello@example.test']);
  });
});

describe('a trial bug report (TRIAL-FEEDBACK)', () => {
  afterEach(() => {
    vi.unstubAllGlobals();
  });

  const bugReport = {
    ...message,
    topic: 'bug_report',
    bugKind: 'looks_wrong',
    message: 'The cover title runs off the card.',
    language: 'en',
    pageContext: {
      pagePath: '/stories/turnul',
      browser: 'Firefox 133 on Windows',
      screenSize: '1440 × 900 window, 1920 × 1080 screen',
    },
  };

  it('puts its kind, page, browser and screen above the words in the staff email', async () => {
    const mail = recorder();
    const response = await handleContact(postJson(bugReport), {
      supportEmail: 'hello@example.test',
      productName: 'Example Stories',
      sendEmail: mail.sendEmail,
      randomDigits: digits,
      now,
    });
    expect(response.status).toBe(200);
    const staff = mail.sent[0]?.email;
    expect(staff?.subject).toBe('[C-2026-0482] Bug report');
    expect(staff?.text).toContain(
      'Kind: Something looks wrong\nPage: /stories/turnul\nBrowser: Firefox 133 on Windows\nScreen: 1440 × 900 window, 1920 × 1080 screen\n\nThe cover title runs off the card.',
    );
  });

  it('saves the same details in the ticket', async () => {
    const fetchMock = vi.fn(() => Promise.resolve(new Response('1042', { status: 200 })));
    vi.stubGlobal('fetch', fetchMock);
    await saveContactTicket(
      contactRequestSchema.parse(bugReport),
      { supabaseUrl: 'http://db.test', anonKey: 'anon', secret: 'secret' },
      now,
    );
    const call = fetchMock.mock.calls[0] as unknown as [string, RequestInit];
    const sent = JSON.parse(String(call[1].body)) as { payload: string };
    const payload = JSON.parse(sent.payload) as { topic: string; message: string };
    expect(payload.topic).toBe('bug_report');
    expect(payload.message.startsWith('Kind: Something looks wrong\nPage: /stories/turnul')).toBe(
      true,
    );
  });

  it('refuses a bug report without its page details, and a question that carries them', async () => {
    const mail = recorder();
    const options = {
      supportEmail: 'x@y.test',
      productName: 'Example Stories',
      sendEmail: mail.sendEmail,
    };
    const withoutPage = { ...bugReport, pageContext: undefined };
    const questionWithPage = { ...message, pageContext: bugReport.pageContext };
    expect((await handleContact(postJson(withoutPage), options)).status).toBe(400);
    expect((await handleContact(postJson(questionWithPage), options)).status).toBe(400);
    expect(mail.sent).toHaveLength(0);
  });

  it('leaves every other message as the person wrote it', () => {
    expect(messageForStaff(contactRequestSchema.parse(message))).toBe(message.message);
  });
});
