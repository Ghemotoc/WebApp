/**
 * Unit tests for the emails about a missing age check, proof or parent's yes (S1-E2-31, S1-E2-32).
 * They cover the worker key, what each email says in both languages, the page its button opens, and
 * marking only what left. The database is faked with a stubbed fetch; nothing leaves the machine.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import {
  ageCheckEmail,
  handleAgeCheckEmails,
  type AgeCheckEmailOptions,
  type ClaimedAgeCheckEmail,
} from './age-check-emails';

const siteUrl = 'https://site.test';

/** One due warning, with any field changed. */
function claimedEmail(changes: Partial<ClaimedAgeCheckEmail> = {}): ClaimedAgeCheckEmail {
  return {
    id: 'member-1',
    kind: 'seven_days_left',
    to: 'writer@example.test',
    language: 'en',
    country_code: 'GB',
    last_day: '2027-01-06',
    can_send_proof: false,
    ...changes,
  };
}

/** The worker's options with a recording email sender, and any field changed. */
function workerOptions(changes: Partial<AgeCheckEmailOptions> = {}) {
  const sent: { to: string; subject: string; text: string }[] = [];
  const options: AgeCheckEmailOptions = {
    supabaseUrl: 'https://db.test',
    anonKey: 'anon',
    workerKey: 'worker-key',
    sender: { name: 'App', email: 'support@example.test' },
    productName: 'App',
    companyName: 'Company',
    sendEmail: (email) => {
      sent.push(email);
      return Promise.resolve();
    },
    readOverrides: () => Promise.resolve(new Map()),
    ...changes,
  };
  return { options, sent };
}

/** The database's call, with the given key. */
function workerCall(key: string): Request {
  return new Request(`${siteUrl}/api/age-check-emails`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${key}` },
  });
}

/** Fakes the database: the claim answers these emails, and every call is recorded. */
function fakeDatabase(claimed: ClaimedAgeCheckEmail[]) {
  const calls: { url: string; body: string }[] = [];
  vi.stubGlobal('fetch', (url: string, init: RequestInit) => {
    calls.push({ url, body: String(init.body) });
    const isClaim = url.endsWith('age_check_email_claim');
    return Promise.resolve(Response.json(isClaim ? claimed : true));
  });
  return calls;
}

afterEach(() => {
  vi.unstubAllGlobals();
});

describe('ageCheckEmail', () => {
  it('gives the date of the deletion, the way to the check and the way to the data', async () => {
    const email = await ageCheckEmail(workerOptions().options, claimedEmail(), siteUrl);

    expect(email.to).toBe('writer@example.test');
    expect(email.subject).toBe('Confirm your age by 6 January 2027 to keep your account');
    expect(email.text).toContain('we delete the account and its stories after 6 January 2027');
    expect(email.text).toContain('https://site.test/age-check\n');
    expect(email.text).toContain('https://site.test/settings#download-my-data');
  });

  it('opens the proof of age page for a member we asked for proof', async () => {
    const claimed = claimedEmail({ can_send_proof: true });

    const email = await ageCheckEmail(workerOptions().options, claimed, siteUrl);

    expect(email.text).toContain('We asked for proof of age');
    expect(email.text).toContain('https://site.test/age-check/proof');
  });

  it('tells a member whose country changed about the check there', async () => {
    const claimed = claimedEmail({ kind: 'new_country' });

    const email = await ageCheckEmail(workerOptions().options, claimed, siteUrl);

    expect(email.subject).toBe('App needs to check your age');
    expect(email.text).toContain('is now United Kingdom');
    expect(email.text).toContain('Do the check by 6 January 2027');
  });

  it('says that the account closes, never that it is deleted, where nothing is deleted (S1-E2-32)', async () => {
    const claimed = claimedEmail({ kind: 'closing_seven_days_left', country_code: 'SE' });

    const email = await ageCheckEmail(workerOptions().options, claimed, siteUrl);

    expect(email.subject).toBe('Send proof of age by 6 January 2027 to keep your account open');
    expect(email.text).toContain('we close the account after 6 January 2027');
    expect(email.text).not.toContain('we delete');
    expect(email.text).toContain('https://site.test/age-check/proof');
  });

  it('warns a writer whose parent has not answered (S1-E2-32)', async () => {
    const claimed = claimedEmail({ kind: 'parent_seven_days_left', country_code: 'RO' });

    const email = await ageCheckEmail(workerOptions().options, claimed, siteUrl);

    expect(email.subject).toContain('A parent or guardian must agree by 6 January 2027');
    expect(email.text).toContain('we delete the account and its stories after 6 January 2027');
    expect(email.text).toContain('https://site.test/parent-consent');
  });

  it('writes to a Romanian member in Romanian', async () => {
    const claimed = claimedEmail({ language: 'ro', kind: 'new_country' });

    const email = await ageCheckEmail(workerOptions().options, claimed, siteUrl);

    expect(email.text).toContain('Regatul Unit');
    expect(email.text).toContain('până pe 6 ianuarie 2027');
  });

  it('leaves no placeholder unfilled in any version', async () => {
    for (const language of ['ro', 'en'] as const) {
      for (const kind of [
        'new_country',
        'seven_days_left',
        'closing_seven_days_left',
        'parent_seven_days_left',
      ] as const) {
        const claimed = claimedEmail({ language, kind });
        const email = await ageCheckEmail(workerOptions().options, claimed, siteUrl);
        expect(`${email.subject} ${email.text}`).not.toContain('{{');
      }
    }
  });

  it('uses the wording staff saved over the file text', async () => {
    const overrides = new Map([['email:ageCheckEmail.warningSubject', 'Last day: {{date}}']]);
    const { options } = workerOptions({ readOverrides: () => Promise.resolve(overrides) });

    const email = await ageCheckEmail(options, claimedEmail(), siteUrl);

    expect(email.subject).toBe('Last day: 6 January 2027');
  });
});

describe('handleAgeCheckEmails', () => {
  it('answers 503 while the worker key is not set', async () => {
    const { options } = workerOptions({ workerKey: undefined });

    expect((await handleAgeCheckEmails(workerCall('anything'), options)).status).toBe(503);
  });

  it('refuses a call with the wrong key', async () => {
    const response = await handleAgeCheckEmails(workerCall('wrong'), workerOptions().options);

    expect(response.status).toBe(401);
  });

  it('marks only the emails that left, so a failed one is tried again', async () => {
    const calls = fakeDatabase([
      claimedEmail({ id: 'member-2', to: 'broken@example.test' }),
      claimedEmail(),
    ]);
    const { options } = workerOptions({
      sendEmail: (email) =>
        email.to.startsWith('broken') ? Promise.reject(new Error('refused')) : Promise.resolve(),
    });

    const response = await handleAgeCheckEmails(workerCall('worker-key'), options);

    expect(await response.json()).toEqual({ sent: 1, failed: 1 });
    const marks = calls.filter((call) => call.url.endsWith('age_check_email_mark_sent'));
    expect(marks.map((call) => JSON.parse(call.body) as unknown)).toEqual([
      { worker_key: 'worker-key', target_user_id: 'member-1', kind: 'seven_days_left' },
    ]);
  });

  it('answers 503 when the database cannot be reached', async () => {
    vi.stubGlobal('fetch', () => Promise.reject(new Error('down')));

    const response = await handleAgeCheckEmails(workerCall('worker-key'), workerOptions().options);

    expect(response.status).toBe(503);
  });
});
