/**
 * Unit tests for the notification emails and the one-click unsubscribe (story S1-E7-02).
 * Who runs it: `npm test`. The database is a fake fetch, so these tests check the worker's own
 * rules: the worker key is needed, each email is in the person's language with its unsubscribe
 * link and headers (none on account, safety and legal emails), the admins' wording wins over the
 * file text, and only the emails that left are marked sent. What the database queues and hands
 * out is pgTAP test 183. Addresses, handles and the product name are made-up examples.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import type { OutgoingEmail } from './contact';
import {
  handleNotificationEmails,
  handleUnsubscribe,
  type ClaimedEmail,
  type EmailNotificationItem,
} from './notification-emails';
import type { LeftOutItem } from './notification-emails/account-copy';

const workerKey = 'test-worker-key';
const unsubscribeKey = 'a'.repeat(48);

/** A reply from one person on chapter 3. */
const reply: EmailNotificationItem = {
  kind: 'comment_reply',
  actors: [{ handle: 'corbu', display_name: 'Corbu' }],
  actor_count: 1,
  story: { slug: 'sarea', title: 'Sarea' },
  chapter: { code: 'abcd1234', title: 'Mina', position: 3 },
  comment_excerpt: 'Ce frumos scrii!',
};

/** Three new followers. */
const followers: EmailNotificationItem = {
  kind: 'new_follower',
  actors: [
    { handle: 'ilinca', display_name: 'Ilinca' },
    { handle: 'corbu', display_name: 'Corbu' },
  ],
  actor_count: 3,
  story: null,
  chapter: null,
  comment_excerpt: null,
};

/** One claimed email. */
function claimed(overrides: Partial<ClaimedEmail>): ClaimedEmail {
  return {
    outbox_id: 'outbox-1',
    to: 'ana@example.test',
    language: 'en',
    delivery: 'instant',
    unsubscribe_key: unsubscribeKey,
    items: [reply],
    ...overrides,
  };
}

/** A fake database: answers the claim, and records what was marked sent. */
function fakeDatabase(claimedEmails: ClaimedEmail[], claimStatus = 200) {
  const marked: string[][] = [];
  vi.stubGlobal(
    'fetch',
    vi.fn(async (url: string, init: RequestInit) => {
      if (url.endsWith('/email_worker_claim')) {
        return new Response(JSON.stringify(claimedEmails), { status: claimStatus });
      }
      marked.push((JSON.parse(String(init.body)) as { outbox_ids: string[] }).outbox_ids);
      return new Response('1', { status: 200 });
    }),
  );
  return marked;
}

/** The options, with a recorder instead of a real sender. */
function options(
  sendEmail: (email: OutgoingEmail) => Promise<void>,
  overrides = new Map<string, string>(),
) {
  return {
    supabaseUrl: 'http://database.test',
    anonKey: 'anon',
    workerKey,
    sender: { name: 'Product', email: 'hello@example.test' },
    productName: 'Product',
    companyName: 'Company',
    companySiteUrl: 'https://company.test',
    sendEmail,
    readOverrides: () => Promise.resolve(overrides),
  };
}

/** The worker's call, with a key or none. */
function postWith(key: string | null): Request {
  const headers: Record<string, string> = key === null ? {} : { Authorization: `Bearer ${key}` };
  return new Request('https://site.test/api/notification-emails', { method: 'POST', headers });
}

/** Runs the worker once and returns what it sent. */
async function sendOnce(claimedEmails: ClaimedEmail[], overrides?: Map<string, string>) {
  fakeDatabase(claimedEmails);
  const sent: OutgoingEmail[] = [];
  await handleNotificationEmails(
    postWith(workerKey),
    options(async (email) => {
      sent.push(email);
    }, overrides),
  );
  return sent;
}

afterEach(() => vi.unstubAllGlobals());

describe('the notification email worker', () => {
  it('refuses a call without the worker key', async () => {
    fakeDatabase([]);
    const response = await handleNotificationEmails(
      postWith('wrong'),
      options(() => Promise.resolve()),
    );
    expect(response.status).toBe(401);
  });

  it('sends nothing while the worker key isn’t set up', async () => {
    const response = await handleNotificationEmails(postWith(workerKey), {
      ...options(() => Promise.resolve()),
      workerKey: undefined,
    });
    expect(response.status).toBe(503);
  });

  it('tells about a reply at once, in English, with the comment and a one-click unsubscribe', async () => {
    const [email] = await sendOnce([claimed({})]);
    expect(email?.subject).toBe('Corbu replied to your comment on chapter 3 of “Sarea”.');
    expect(email?.text).toContain('“Ce frumos scrii!”');
    expect(email?.text).toContain(`https://site.test/unsubscribe?key=${unsubscribeKey}`);
    expect(email?.headers).toEqual({
      'List-Unsubscribe': `<https://site.test/api/unsubscribe?key=${unsubscribeKey}>`,
      'List-Unsubscribe-Post': 'List-Unsubscribe=One-Click',
    });
  });

  it('writes a Romanian daily digest with every notification in it', async () => {
    const [email] = await sendOnce([
      claimed({ language: 'ro', delivery: 'daily', items: [reply, followers] }),
    ]);
    expect(email?.subject).toBe('Rezumat zilnic de pe Product');
    expect(email?.text).toContain(
      'Corbu a răspuns la comentariul tău de la capitolul 3 din „Sarea”.',
    );
    expect(email?.text).toContain('Ilinca, Corbu și încă o persoană au început să te urmărească.');
  });

  it('tells a follower once that the story is finished, naming the story (BOOKS B06)', async () => {
    const finished: EmailNotificationItem = {
      kind: 'story_completed',
      actors: [{ handle: 'corbu', display_name: 'Corbu' }],
      actor_count: 1,
      story: { slug: 'sarea', title: 'Sarea' },
      chapter: { code: 'abcd1234', title: 'Mina', position: 15 },
      comment_excerpt: null,
    };
    const [english] = await sendOnce([claimed({ items: [finished] })]);
    expect(english?.subject).toBe('Corbu finished “Sarea”.');
    const [romanian] = await sendOnce([claimed({ language: 'ro', items: [finished] })]);
    expect(romanian?.subject).toBe('Corbu a terminat „Sarea”.');
  });

  it('tells a series follower that a book joined, naming the book (PREMIUM-2d)', async () => {
    const joined: EmailNotificationItem = {
      kind: 'series_new_book',
      actors: [{ handle: 'corbu', display_name: 'Corbu' }],
      actor_count: 1,
      story: { slug: 'sarea', title: 'Sarea' },
      chapter: null,
      comment_excerpt: null,
    };
    const [english] = await sendOnce([claimed({ items: [joined] })]);
    expect(english?.subject).toBe('Corbu added “Sarea” to a series you follow.');
    const [romanian] = await sendOnce([claimed({ language: 'ro', items: [joined] })]);
    expect(romanian?.subject).toBe('Corbu a adăugat „Sarea” într-o serie pe care o urmărești.');
  });

  it('in Romanian the verb and the count agree with 1, 2, 5 and 23 people (S1-E18-20)', async () => {
    const [first, second] = followers.actors;
    const subjectFor = async (people: number) => {
      const actors = [first, second].slice(0, people).filter((actor) => actor !== undefined);
      const [email] = await sendOnce([
        claimed({ language: 'ro', items: [{ ...followers, actors, actor_count: people }] }),
      ]);
      return email?.subject;
    };
    expect(await subjectFor(1)).toBe('Ilinca a început să te urmărească.');
    expect(await subjectFor(2)).toBe('Ilinca și Corbu au început să te urmărească.');
    expect(await subjectFor(5)).toBe(
      'Ilinca, Corbu și încă 3 persoane au început să te urmărească.',
    );
    expect(await subjectFor(23)).toBe(
      'Ilinca, Corbu și încă 21 de persoane au început să te urmărească.',
    );
  });

  it('a line with one name left keeps the singular verb, whatever the count says (S1-E18-20)', async () => {
    const oneLeft = { ...followers, actors: followers.actors.slice(0, 1) };
    const [email] = await sendOnce([claimed({ language: 'ro', items: [oneLeft] })]);
    expect(email?.subject).toBe('Ilinca a început să te urmărească.');
  });

  it('emails a private message by who wrote it and a link to the chat, never the words (IDEAS-2)', async () => {
    const message: EmailNotificationItem = {
      kind: 'new_message',
      actors: [{ handle: 'corbu', display_name: 'Corbu' }],
      actor_count: 2,
      story: null,
      chapter: null,
      comment_excerpt: null,
      is_request: false,
    };
    const [email] = await sendOnce([claimed({ delivery: 'message', items: [message] })]);
    expect(email?.subject).toBe('Corbu sent you 2 private messages.');
    expect(email?.text).toContain('Emails never include a message’s words');
    expect(email?.text).toContain('Open the chat: https://site.test/messages/corbu');
    expect(email?.text).toContain('https://site.test/settings#messages');
    expect(email?.headers?.['List-Unsubscribe-Post']).toBe('List-Unsubscribe=One-Click');
  });

  it('calls a waiting first message a message request, in Romanian too (IDEAS-2)', async () => {
    const request: EmailNotificationItem = {
      kind: 'new_message',
      actors: [{ handle: 'corbu', display_name: 'Corbu' }],
      actor_count: 1,
      story: null,
      chapter: null,
      comment_excerpt: null,
      is_request: true,
    };
    const [email] = await sendOnce([
      claimed({ language: 'ro', delivery: 'message', items: [request] }),
    ]);
    expect(email?.subject).toBe('Corbu ți-a trimis o cerere de mesaj.');
    expect(email?.text).toContain('Deschide conversația: https://site.test/messages/corbu');
  });

  it('sends a moderation decision without an unsubscribe link, saying it is always sent', async () => {
    const decision: EmailNotificationItem = {
      ...followers,
      kind: 'moderation_decision',
      actors: [],
      actor_count: 0,
    };
    const [email] = await sendOnce([
      claimed({ delivery: 'required', unsubscribe_key: null, items: [decision] }),
    ]);
    expect(email?.subject).toBe('A moderation decision about something you posted');
    expect(email?.text).toContain('so always sent');
    expect(email?.text).not.toContain('/unsubscribe');
    expect(email?.headers).toBeUndefined();
  });

  it('sends a new way to log in with its own subject, never naming which one (S1-E2-09)', async () => {
    const loginMethod: EmailNotificationItem = {
      ...followers,
      kind: 'login_method_added',
      actors: [],
      actor_count: 0,
    };
    const [email] = await sendOnce([
      claimed({ delivery: 'required', unsubscribe_key: null, items: [loginMethod] }),
    ]);
    expect(email?.subject).toBe('A change to how you log in to Product');
    expect(email?.text).toContain('A new way to log in was connected to the account.');
    expect(email?.text).not.toMatch(/Google|Apple|Microsoft|passkey/);
    expect(email?.text).toContain('so always sent');
    expect(email?.headers).toBeUndefined();
  });

  it('sends "You’re in" always, with a link to log in and no code (WAITLIST-1)', async () => {
    const admitted: EmailNotificationItem = {
      ...followers,
      kind: 'waitlist_admitted',
      actors: [],
      actor_count: 0,
    };
    const [email] = await sendOnce([
      claimed({ delivery: 'required', unsubscribe_key: null, items: [admitted] }),
    ]);
    expect(email?.subject).toBe('You’re in: the Product account is open');
    expect(email?.text).toContain('Your place came up');
    expect(email?.text).toMatch(/Log in to start: \S+\/sign-in/);
    expect(email?.text).toContain('so always sent');
    expect(email?.headers).toBeUndefined();
  });

  /**
   * Sends the one always-sent email of an unused-account kind and returns it (INACTIVE-2).
   * Input: the notification kind. Returns the email the sender built, or undefined.
   */
  async function sendUnusedAccountEmail(kind: EmailNotificationItem['kind']) {
    const item: EmailNotificationItem = { ...followers, kind, actors: [], actor_count: 0 };
    const [email] = await sendOnce([
      claimed({ delivery: 'required', unsubscribe_key: null, items: [item] }),
    ]);
    return email;
  }

  it('nudges an unused account with the rule and how to keep it, no date (INACTIVE-2)', async () => {
    const email = await sendUnusedAccountEmail('account_unused_nudge');
    expect(email?.subject).toBe('The Product account hasn’t been used for a while');
    expect(email?.text).toContain('Accounts unused for 5 years close');
    expect(email?.text).toMatch(/Log in to keep it: \S+\/sign-in/);
    expect(email?.headers).toBeUndefined();
  });

  it('warns an unused account 30 days before closing and promises the download link (INACTIVE-2)', async () => {
    const email = await sendUnusedAccountEmail('account_unused_month');
    expect(email?.subject).toBe('The Product account closes in 30 days');
    expect(email?.text).toContain('we email a download link');
    expect(email?.text).toMatch(/Log in to keep it: \S+\/sign-in/);
    expect(email?.text).toContain('so always sent');
  });

  it('tells an unused account it closed, with a link that logs in and opens the download page (INACTIVE-2)', async () => {
    // No data travels in the email itself: the link asks for a log-in first.
    const email = await sendUnusedAccountEmail('account_unused_closed');
    expect(email?.subject).toBe('The Product account is closed: download the data within 14 days');
    expect(email?.text).toContain('Downloading doesn’t keep the account');
    expect(email?.text).toMatch(
      /Log in to download the data: \S+\/sign-in\?next=%2Faccount-closing/,
    );
  });

  it('tells a teacher their class is archived, always, naming the class (S1-E8-12)', async () => {
    const archived: EmailNotificationItem = {
      ...followers,
      kind: 'class_archived',
      actors: [],
      actor_count: 0,
      space: { slug: 'clasa-a-vii-a', name: 'Clasa a VII-a' },
    };
    const [email] = await sendOnce([
      claimed({ delivery: 'required', unsubscribe_key: null, items: [archived] }),
    ]);
    expect(email?.subject).toBe('Class space archived: the certificates stay');
    expect(email?.text).toContain('“Clasa a VII-a” is archived');
    expect(email?.text).toContain('can still be exported with real names');
    expect(email?.headers).toBeUndefined();
  });

  it('tells the person a data request needs more time, with the date and the reason (S1-E11-09)', async () => {
    const extended: EmailNotificationItem = {
      ...followers,
      kind: 'data_request_extended',
      actors: [],
      actor_count: 0,
      data_request: {
        reference: 'D-000007',
        deadline: '2027-04-28',
        extension_reason: 'Many stories to gather.',
      },
    };
    const [email] = await sendOnce([
      claimed({ delivery: 'required', unsubscribe_key: null, items: [extended] }),
    ]);
    expect(email?.subject).toBe('We need more time for your data request');
    expect(email?.text).toContain('data request D-000007');
    expect(email?.text).toContain('by 28 April 2027');
    expect(email?.text).toContain('Why: Many stories to gather.');
    expect(email?.headers).toBeUndefined();
  });

  it('asks the person, always, whether a data request was theirs (S1-E11-09)', async () => {
    const confirm: EmailNotificationItem = {
      ...followers,
      kind: 'data_request_confirm',
      actors: [],
      actor_count: 0,
      data_request: { reference: 'D-000008', deadline: '2027-02-28', extension_reason: null },
    };
    const [email] = await sendOnce([
      claimed({ delivery: 'required', unsubscribe_key: null, items: [confirm] }),
    ]);
    expect(email?.subject).toBe('Did you send this data request?');
    expect(email?.text).toContain('(D-000008)');
    expect(email?.text).toContain('Settings › Data requests');
  });

  it('tells the person, always, that the copy of their data is ready, never sending it (S1-E11-09)', async () => {
    const ready: EmailNotificationItem = {
      ...followers,
      kind: 'data_request_copy_ready',
      actors: [],
      actor_count: 0,
      data_request: { reference: 'D-000009', deadline: '2027-02-28', extension_reason: null },
    };
    const [email] = await sendOnce([
      claimed({ delivery: 'required', unsubscribe_key: null, items: [ready] }),
    ]);
    expect(email?.subject).toBe('The data copy is ready');
    expect(email?.text).toContain('(D-000009)');
    expect(email?.text).toContain('seven days');
    expect(email?.text).toContain('We never email data.');
    expect(email?.headers).toBeUndefined();
  });

  it('sends a branded HTML part with the link back as the button and a one-click unsubscribe link (S1-E11-19)', async () => {
    const [email] = await sendOnce([claimed({})]);
    const html = email?.html ?? '';
    expect(html).toContain('<html lang="en">');
    // Board E03: an instant email is headed by its intro, and its line is the text.
    expect(html).toContain('>Something new on Product</h1>');
    expect(html).toContain('Corbu replied to your comment on chapter 3 of “Sarea”.');
    expect(html).toContain('href="https://site.test/notifications"');
    expect(html).toContain('>See everything on Product</a>');
    expect(html).toContain(
      `<a href="https://site.test/unsubscribe?key=${unsubscribeKey}" style="color:#CA064B">Stop these emails in one click</a>`,
    );
    expect(html).not.toContain('https://company.test');
    expect(html).toContain('src="https://site.test/brand/email-logo.png"');
    // Robert, 27 Nov 2026: neither part names the company.
    expect(email?.text).not.toContain('An app by');
  });

  it('lists a Romanian round-up’s lines in the HTML part, in Romanian', async () => {
    const [email] = await sendOnce([
      claimed({ language: 'ro', delivery: 'daily', items: [reply, followers] }),
    ]);
    const html = email?.html ?? '';
    expect(html).toContain('<html lang="ro">');
    expect(html).toContain('>Rezumat zilnic de pe Product</h1>');
    expect(html).toContain('Ilinca, Corbu și încă o persoană au început să te urmărească.');
    expect(html).toContain('>Vezi totul pe Product</a>');
    expect(html).toContain('Sau lipește linkul în browser:');
  });

  it('gives an email that is always sent no unsubscribe link in its HTML part either', async () => {
    const decision: EmailNotificationItem = {
      ...followers,
      kind: 'moderation_decision',
      actors: [],
      actor_count: 0,
    };
    const [email] = await sendOnce([
      claimed({ delivery: 'required', unsubscribe_key: null, items: [decision] }),
    ]);
    expect(email?.html).toContain('so always sent');
    expect(email?.html).not.toContain('/unsubscribe');
  });

  it('uses the admins’ wording in the HTML part too', async () => {
    const overrides = new Map([
      ['email:notificationEmails.unsubscribe', 'No more of these: {{link}}'],
    ]);
    const [email] = await sendOnce([claimed({})], overrides);
    expect(email?.html).toContain('>No more of these</a>');
    expect(email?.text).toContain(
      `No more of these: https://site.test/unsubscribe?key=${unsubscribeKey}`,
    );
  });

  it('uses the admins’ wording when there is an override', async () => {
    const overrides = new Map([
      ['email:notificationEmails.subjectDigest', 'Today on {{productName}}'],
    ]);
    const [email] = await sendOnce([claimed({ delivery: 'daily' })], overrides);
    expect(email?.subject).toBe('Today on Product');
  });

  it('marks only the emails that left', async () => {
    const marked = fakeDatabase([
      claimed({}),
      claimed({ outbox_id: 'outbox-2', to: 'bad@example.test' }),
    ]);
    const response = await handleNotificationEmails(
      postWith(workerKey),
      options((email) =>
        email.to === 'bad@example.test' ? Promise.reject(new Error('down')) : Promise.resolve(),
      ),
    );
    expect(await response.json()).toEqual({ sent: 1, failed: 1 });
    expect(marked).toEqual([['outbox-1']]);
  });

  it('answers 503 when the database can’t be reached', async () => {
    fakeDatabase([], 500);
    const response = await handleNotificationEmails(
      postWith(workerKey),
      options(() => Promise.resolve()),
    );
    expect(response.status).toBe(503);
  });
});

describe('the email about a ban (S1-E13-14)', () => {
  const ban = {
    kind: 'moderation_decision',
    actors: [],
    actor_count: 0,
    story: null,
    chapter: null,
    comment_excerpt: null,
    ban_reasons: {
      reference: 'S-000012',
      case_reference: 'C-000123',
      item_type: 'chapter',
      item_summary: 'Chapter 3 of The Harbor',
      facts: 'The chapter calls for an attack.',
      ground: 'law',
      ground_key: 'terrorism',
      automated_detection: false,
      automated_decision: false,
      issued_at: '2026-12-23T10:00:00+00:00',
      appeal_until: '2027-06-23T10:00:00+00:00',
    },
  } satisfies EmailNotificationItem;

  /** The one email about a ban, in a language, with some of the reasons changed. */
  async function banEmail(
    language: 'en' | 'ro',
    changed: Partial<NonNullable<EmailNotificationItem['ban_reasons']>> = {},
    overrides?: Map<string, string>,
  ) {
    const item = { ...ban, ban_reasons: { ...ban.ban_reasons, ...changed } };
    const [email] = await sendOnce(
      [claimed({ language, delivery: 'required', unsubscribe_key: null, items: [item] })],
      overrides,
    );
    return email;
  }

  it('gives the reasons and the ways to complain, because the person can’t sign in to read them', async () => {
    const email = await banEmail('en');
    expect(email?.subject).toBe('The account is closed');
    // The parts of a statement of reasons (DSA art. 17(3)).
    for (const words of [
      'Decided 23 December 2026 · C-000123',
      'About: Chapter 3 of The Harbor',
      'What we did: The account stays closed. Its email can’t join again while the ban lasts.',
      'Why: The chapter calls for an attack.',
      'The law: terrorist content',
      'How we found it: Someone reported it',
      'To appeal, reply to this email by 23 June 2027.',
      'an out-of-court dispute body or to a court',
      'https://site.test/legal/terms',
    ]) {
      expect(email?.text).toContain(words);
    }
    // Nothing sends the person to a page that needs a sign-in.
    expect(email?.text).not.toContain('/notifications');
  });

  it('names the earlier words a ban is about, with their day, only when there are any (S1-E10-40)', async () => {
    const earlier = {
      kept_text_at: '2026-12-26T10:40:00Z',
      kept_text_words: 'Cruel <b>words</b>.',
    };
    const email = await banEmail('en', earlier);
    expect(email?.text).toContain(
      'This decision is about your text as it was on 26 December 2026: “Cruel <b>words</b>.”',
    );
    expect(email?.html).not.toContain('<b>words</b>');
    expect((await banEmail('en'))?.text).not.toContain('as it was on');
  });

  it('names a private message without quoting it, in both languages', async () => {
    const message = { item_type: 'message', item_summary: null };
    expect((await banEmail('en', message))?.text).toContain('About: A private message');
    const romanian = await banEmail('ro', message);
    expect(romanian?.subject).toBe('Contul este închis');
    expect(romanian?.text).toContain('Un mesaj privat');
    expect(romanian?.text).toContain('până la 23 iunie 2027');
    expect((await banEmail('en', { item_type: 'comment', item_summary: null }))?.text).toContain(
      'About: One item',
    );
  });
});

describe('the email about a closed account, with a copy of the data (S1-E13-10)', () => {
  const copy = {
    token: 'copy-token',
    days: 7,
    hours: 1,
    left_out: [
      {
        item_type: 'chapter',
        reason: 'terrorism',
        reference: 'C-000123',
        story_title: 'The Harbor',
        chapter_position: 3,
      },
      {
        item_type: 'comment',
        reason: 'authority_order',
        reference: 'C-000124',
        story_title: null,
        chapter_position: null,
      },
    ],
  };
  const nobody = { actors: [], actor_count: 0, story: null, chapter: null, comment_excerpt: null };

  const reasons = {
    reference: 'S-000012',
    case_reference: 'C-000123',
    item_type: 'chapter',
    item_summary: 'Chapter 3 of The Harbor',
    facts: 'The chapter calls for an attack.',
    ground: 'law',
    ground_key: 'terrorism',
    automated_detection: false,
    automated_decision: false,
    ban_can_end: true,
    issued_at: '2026-12-23T10:00:00+00:00',
    appeal_until: '2027-06-23T10:00:00+00:00',
  } as const;

  it('gives the reasons, how to appeal, how long the link works and what is left out', async () => {
    const ban = {
      ...nobody,
      kind: 'moderation_decision',
      ban_reasons: reasons,
      account_copy: copy,
    } as const;
    const [email] = await sendOnce([
      claimed({ delivery: 'required', unsubscribe_key: null, items: [ban] }),
    ]);
    expect(email?.subject).toBe('The account is closed. A copy of the data is ready');
    // The parts of a statement of reasons (DSA art. 17(3)), because the person can't sign in to read
    // them, then the copy.
    for (const words of [
      'Decided 23 December 2026 · C-000123',
      'About: Chapter 3 of The Harbor',
      'What we did: The account is closed. The Terms, section 15',
      'Why: The chapter calls for an attack.',
      'The law: terrorist content',
      'How we found it: Someone reported it',
      'To appeal, reply to this email by 23 June 2027.',
      'works for 7 days',
      'works for 60 more minutes',
      'ask for a new one',
      'Chapter 3 of “The Harbor”: terrorist content (case C-000123)',
      'One item: an authority ordered its removal (case C-000124)',
    ]) {
      expect(email?.text).toContain(words);
    }
    expect(email?.text).toContain('https://site.test/account-copy#copy-token');
  });

  it('tells about a message from the team without a word of it (S1-E10-41)', async () => {
    const [email] = await sendOnce([
      claimed({
        delivery: 'required',
        unsubscribe_key: null,
        items: [{ ...nobody, kind: 'team_message' }],
      }),
    ]);
    expect(email?.subject).toBe('You have a message from the team');
    expect(email?.text).toContain('Open notifications to read it.');
  });

  it('says when a machine translated the text for the moderator (S1-E18-04)', async () => {
    const ban = {
      ...nobody,
      kind: 'moderation_decision',
      ban_reasons: { ...reasons, machine_translated: true },
      account_copy: copy,
    } as const;
    const [email] = await sendOnce([
      claimed({ delivery: 'required', unsubscribe_key: null, items: [ban] }),
    ]);
    expect(email?.text).toContain('A machine translated the text for the moderator.');
  });

  it('a new link comes in a letter of its own, in the person’s language, with nothing about left-out items when there are none', async () => {
    const noItems: LeftOutItem[] = [];
    const letter: EmailNotificationItem = {
      ...nobody,
      kind: 'account_copy',
      account_copy: { ...copy, left_out: noItems },
    };
    const [email] = await sendOnce([
      claimed({ language: 'ro', delivery: 'required', unsubscribe_key: null, items: [letter] }),
    ]);
    expect(email?.subject).toBe('Contul e închis. O copie a datelor e gata');
    expect(email?.text).toContain('https://site.test/account-copy#copy-token');
    expect(email?.text).not.toContain('Lipsește din copie');
  });
});

describe('the letter before the data of a banned account is deleted (S1-E13-11)', () => {
  const nobody = { actors: [], actor_count: 0, story: null, chapter: null, comment_excerpt: null };
  const deletion = {
    delete_on: '2027-01-06',
    reference: 'D-000042',
    keep_years: 3,
    waits: false,
    keeps_evidence: false,
    username: null,
  };
  const noItems: LeftOutItem[] = [];
  const copy = { token: 'copy-token', days: 7, hours: 1, left_out: noItems };

  /** Writes the letter and returns it. */
  async function letter(
    changes: Partial<EmailNotificationItem['account_deletion']>,
    language: 'ro' | 'en',
    hasCopy = true,
  ) {
    const item: EmailNotificationItem = {
      ...nobody,
      kind: 'account_deletion',
      account_deletion: { ...deletion, ...changes },
      ...(hasCopy ? { account_copy: copy } : {}),
    };
    const [email] = await sendOnce([
      claimed({ language, delivery: 'required', unsubscribe_key: null, items: [item] }),
    ]);
    return email;
  }

  it('says what goes and when, what stays and why, and how to stop it, object or complain', async () => {
    const email = await letter({}, 'en');
    expect(email?.subject).toBe('The data in the account will be deleted on 6 January 2027');
    for (const words of [
      '(D-000042)',
      'On 6 January 2027 we delete the stories, chapters, comments, forum posts, messages, pictures and profile',
      'even if an appeal is won',
      'https://site.test/account-copy#copy-token',
      'for 3 years after the ban',
      'Section 5 of the Privacy notice',
      'stop the deletion',
      'object to what we keep',
      'right away',
      'data protection authority',
    ]) {
      expect(email?.text).toContain(words);
    }
    // Nothing is open and there is no evidence, so neither is mentioned.
    expect(email?.text).not.toContain('open case');
    expect(email?.text).not.toContain('police');
  });

  it('says what waits for an open appeal and that the evidence stays, and never names the police', async () => {
    const email = await letter({ waits: true, keeps_evidence: true, keep_years: 5 }, 'en');
    expect(email?.text).toContain('kept until it ends');
    expect(email?.text).toContain('evidence in this case');
    expect(email?.text).not.toContain('police');
    expect(email?.text).toContain('for 5 years');
  });

  it('is in Romanian for a Romanian account, and names no request when there was none', async () => {
    const email = await letter({ reference: null }, 'ro');
    expect(email?.subject).toBe('Datele din cont se șterg pe 6 ianuarie 2027');
    expect(email?.text).toContain('Pe 6 ianuarie 2027 ștergem');
    expect(email?.text).not.toContain('Am primit cererea');
  });

  it('says that the twelve months are over when nobody asked, and how to object', async () => {
    const email = await letter({ reference: null, kept_months: 12 }, 'en');
    expect(email?.text).toContain('keeps its content for 12 months. That time ends on 6 January');
    expect(email?.text).toContain('object to the deletion');
    expect(email?.text).toContain('https://site.test/account-copy#copy-token');
    expect(email?.text).not.toContain('stop the deletion');
    const romanian = await letter({ reference: null, kept_months: 12 }, 'ro');
    expect(romanian?.text).toContain('se păstrează 12 luni');
  });

  it('says 30 days and what waits for an account closed because of age (S1-E2-32)', async () => {
    const changes = { reference: null, kept_days: 30, waits: true, waits_fully: true };
    const email = await letter(changes, 'en');
    expect(email?.text).toContain('Its content is kept for 30 days. That time ends on 6 January');
    expect(email?.text).toContain('Nothing is deleted until it is decided');
    expect(email?.text).not.toContain('The rest is deleted on time');
    expect(email?.text).toContain('for 3 years after the ban');
    expect(email?.text).toContain('object to the deletion');
    expect((await letter(changes, 'ro'))?.text).toContain('se păstrează 30 de zile');
  });

  it('names no years for a ban that ends with the content (S1-E2-32)', async () => {
    const sameDay = await letter({ kept_months: 12, ban_ends_on: '2027-01-05' }, 'en');
    expect(sameDay?.text).toContain('are deleted on the same day');
    expect(sameDay?.text).not.toContain('3 years');
    const later = await letter({ ban_ends_on: '2027-12-01' }, 'en');
    expect(later?.text).toContain('We keep them until 1 December 2027');
  });

  it('goes to a parent with the username and without the copy or how to hurry it', async () => {
    const email = await letter({ username: 'inkwolf', keep_years: null }, 'en', false);
    expect(email?.text).toContain('The account “inkwolf”');
    expect(email?.text).toContain('https://site.test/legal/privacy');
    expect(email?.text).not.toContain('account-copy');
    expect(email?.text).not.toContain('right away');
    // No number of years: five would tell the parent about a child image case.
    expect(email?.text).toContain('Section 5 of the Privacy notice says for how long');
    expect(email?.text).not.toMatch(/\d+ years/);
    // Nor a date: the paragraph is the same for every ban (S1-E13-11; Laura, LEGAL).
    const forAge = { username: 'inkwolf', keep_years: null, ban_ends_on: '2027-12-01' };
    expect((await letter(forAge, 'en', false))?.text).toBe(email?.text);
  });
});

describe('the one-click unsubscribe', () => {
  /** A fake database that knows one key. */
  function fakeKeys() {
    vi.stubGlobal(
      'fetch',
      vi.fn(async (_url: string, init: RequestInit) => {
        const body = JSON.parse(String(init.body)) as { unsubscribe_key: string };
        return new Response(JSON.stringify(body.unsubscribe_key === unsubscribeKey));
      }),
    );
  }
  const database = { supabaseUrl: 'http://database.test', anonKey: 'anon' };

  it('stops the emails for a known key', async () => {
    fakeKeys();
    const response = await handleUnsubscribe(
      new Request(`https://site.test/api/unsubscribe?key=${unsubscribeKey}`, { method: 'POST' }),
      database,
    );
    expect(response.status).toBe(200);
  });

  it('answers 404 for an unknown key and 405 for anything but POST', async () => {
    fakeKeys();
    const unknown = await handleUnsubscribe(
      new Request('https://site.test/api/unsubscribe?key=nope', { method: 'POST' }),
      database,
    );
    const opened = await handleUnsubscribe(
      new Request(`https://site.test/api/unsubscribe?key=${unsubscribeKey}`),
      database,
    );
    expect(unknown.status).toBe(404);
    expect(opened.status).toBe(405);
  });
});

describe('the outcome of an appeal, to a person who can’t sign in (S1-E10-30)', () => {
  const nobody = { actors: [], actor_count: 0, story: null, chapter: null, comment_excerpt: null };
  const upheld = {
    reference: 'A-000123',
    outcome: 'upheld',
    message: 'The link was in 40 comments.',
    by_another_moderator: true,
    is_open: false,
    content_deleted_on: null,
  } as const;

  /** Writes the email and returns it. */
  async function answer(
    changes: Partial<NonNullable<EmailNotificationItem['appeal_outcome']>>,
    language: 'ro' | 'en' = 'en',
  ) {
    const item: EmailNotificationItem = {
      ...nobody,
      kind: 'appeal_outcome',
      appeal_outcome: { ...upheld, ...changes },
    };
    const [email] = await sendOnce([
      claimed({ language, delivery: 'required', unsubscribe_key: null, items: [item] }),
    ]);
    return email;
  }

  it('says that the decision stands, why, who looked at it and where else to complain', async () => {
    const email = await answer({});
    expect(email?.subject).toBe('The answer to appeal A-000123');
    for (const words of [
      'after appeal A-000123. The decision stands.',
      'A moderator who didn’t make the first decision',
      'Why: The link was in 40 comments.',
      'out-of-court dispute body or to a court',
      'https://site.test/legal/terms',
    ]) {
      expect(email?.text).toContain(words);
    }
  });

  it('says that the account is open again, with the log-in page', async () => {
    const email = await answer({ outcome: 'overturned', is_open: true });
    expect(email?.text).toContain('We changed the decision.');
    expect(email?.text).toContain('The account is open again.');
    expect(email?.text).toContain('Log in: https://site.test/sign-in');
    expect(email?.text).not.toContain('brought back');
    expect(email?.text).not.toContain('out-of-court');
  });

  it('says so when the content was deleted before the appeal was won', async () => {
    const email = await answer({
      outcome: 'overturned',
      is_open: true,
      content_deleted_on: '2027-01-06',
    });
    expect(email?.text).toContain('deleted on 6 January 2027 and can’t be brought back');
  });

  it('never claims another moderator when nobody else could decide, and is in Romanian for a Romanian account', async () => {
    const email = await answer({ by_another_moderator: false }, 'ro');
    expect(email?.subject).toBe('Răspunsul la contestația A-000123');
    expect(email?.text).toContain('Decizia rămâne.');
    expect(email?.text).not.toContain('prima decizie');
  });
});
describe('the email about a reversed decision (S1-E10-34)', () => {
  /** Writes the email for an account that is open again, or still closed. */
  async function reversal(isOpen: boolean) {
    const item: EmailNotificationItem = {
      kind: 'decision_reversed',
      actors: [],
      actor_count: 0,
      story: null,
      chapter: null,
      comment_excerpt: null,
      decision_reversed: {
        subject: 'A decision was reversed',
        message: 'Someone else used the account.\n\nChoose a new password.',
        is_open: isOpen,
      },
    };
    const [email] = await sendOnce([
      claimed({ language: 'en', delivery: 'required', unsubscribe_key: null, items: [item] }),
    ]);
    return email;
  }

  it('holds the team’s message under its own subject, with the log-in page', async () => {
    const email = await reversal(true);
    expect(email?.subject).toBe('A decision was reversed');
    expect(email?.text).toContain('Someone else used the account.\n\nChoose a new password.');
    expect(email?.text).toContain('Log in: https://site.test/sign-in');
    expect(email?.text).not.toContain('/unsubscribe');
  });

  it('never sends a member to log in while the account stays closed', async () => {
    const email = await reversal(false);
    expect(email?.text).toContain('https://site.test/legal/terms');
    expect(email?.text).not.toContain('/sign-in');
  });
});
