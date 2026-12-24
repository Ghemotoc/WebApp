/**
 * Unit tests for the emails' languages (story S1-E18-03): a language's emails are used as soon as its
 * files have a line in emailTextsByLanguage, English stands in for a language or a text that isn't
 * there, and no finished translation is left out. Swedish plays the new language: each test starts
 * without its real texts (S1-E18-05) and adds a made-up set. Who runs it: `npm test`.
 */
import { afterEach, beforeEach, describe, expect, it } from 'vitest';

import { ageCheckEmail } from './age-check-emails';
import { acknowledgementEmails } from './notice';
import { emailWordsFor } from './email-reader';
import {
  emailDateLocale,
  emailLanguageFor,
  emailTextsByLanguage,
  emailTextsIn,
  statementTextsIn,
} from './email-texts';
import { consentEmail } from './parent-consent/emails';
import { composeSupportEmail } from './support-emails';
import { reminderLanguageOf } from './send-email';

/** Adds a few Swedish texts, as the language's own story will add them all. */
function addSwedish() {
  emailTextsByLanguage.sv = {
    email: {
      signOff: 'Teamet på {{productName}}',
      parentConsent: { requestSubject: 'Svara för {{handle}}' },
      noticeReceived: {
        subject: 'Din anmälan ({{reference}})',
        notice: 'Vi fick {{reference}} den {{time}}.',
      },
      ageCheckEmail: { checkAction: 'Gör ålderskontrollen till {{date}}: {{link}}' },
    },
    statements: { decisions: { did: { ban: 'Vi stängde kontot.' } } },
  };
}

/** The languages with real emails, kept so each test can put them back. */
const writtenEmails = { ...emailTextsByLanguage };

beforeEach(() => {
  delete emailTextsByLanguage.sv;
});

afterEach(() => {
  Object.assign(emailTextsByLanguage, writtenEmails);
});

const names = { productName: 'Example', companyName: 'Example' };

describe('the language of an email', () => {
  it('is the person’s own when its emails are written, else English, never Romanian', () => {
    expect(['ro', 'en', 'sv', 'xx', null, undefined].map(emailLanguageFor)).toEqual([
      'ro',
      'en',
      'en',
      'en',
      'en',
      'en',
    ]);
    addSwedish();
    expect(emailLanguageFor('sv')).toBe('sv');
  });

  it('writes the dates in the language of the words', () => {
    expect(emailDateLocale('sv')).toBe('en-GB');
    addSwedish();
    expect(emailDateLocale('sv')).toBe('sv');
  });

  it('uses English for a text the translation does not have yet', () => {
    addSwedish();
    const texts = emailTextsIn('sv');
    expect(texts.signOff).toBe('Teamet på {{productName}}');
    expect(texts.pasteLink).toBe(emailTextsIn('en').pasteLink);
    expect(texts.parentConsent).toMatchObject({
      requestSubject: 'Svara för {{handle}}',
      refusedSubject: (emailTextsIn('en').parentConsent as Record<string, string>).refusedSubject,
    });
    expect(statementTextsIn('sv')).toMatchObject({
      decisions: { did: { ban: 'Vi stängde kontot.' } },
    });
  });

  it('lets staff’s own wording win, read for the language that is used', async () => {
    addSwedish();
    const asked: string[] = [];
    const words = await emailWordsFor('sv', {
      ...names,
      readOverrides: async (locale) => {
        asked.push(locale);
        return new Map([['email:signOff', 'Vi på {{productName}}']]);
      },
    });
    expect([asked, words.language, words.read('signOff')]).toEqual([['sv'], 'sv', 'Vi på Example']);
  });

  it('keeps the file text when staff’s wording can’t be read', async () => {
    const words = await emailWordsFor('ro', {
      ...names,
      readOverrides: () => Promise.reject(new Error('down')),
    });
    expect(words.read('signOff')).toBe('Echipa Example');
  });

  it('has a line for every language whose emails are written', () => {
    // A translation that lands in src/locales without its line here would never be sent.
    const files = import.meta.glob('../src/locales/*/email.json');
    const written = Object.keys(files).map((path) => path.split('/').at(-2));
    expect(Object.keys(writtenEmails).sort()).toEqual(written.sort());
  });
});

describe('the emails in a new language', () => {
  it('ask a parent or guardian in the language picked for them', () => {
    addSwedish();
    const email = consentEmail(
      'request',
      'parent@example.test',
      { handle: 'corbu', link: 'https://example.test/x', deadline: '1' },
      {
        ...names,
        language: 'sv',
        overrides: new Map(),
        supportEmail: 'help@example.test',
        siteUrl: 'https://example.test',
      },
    );
    expect(email.subject).toBe('Svara för corbu');
    expect(email.html).toContain('<html lang="sv">');
  });

  it('confirm a report with the time in that language', async () => {
    addSwedish();
    const [email] = await acknowledgementEmails(
      {
        kind: 'notice',
        reason: 'spam',
        contentUrl: '/s/x',
        explanation: 'Links.',
        notifierName: 'Ana',
        notifierEmail: 'ana@example.test',
        goodFaith: true,
        language: 'sv',
      },
      { reference: 'N-000007', receivedAt: '2026-10-25T09:00:00Z', mayEmailNotifier: true },
      { ...names, supportEmail: 'help@example.test' },
    );
    expect(email?.subject).toBe('Din anmälan (N-000007)');
    expect(email?.text).toContain('25 oktober 2026');
  });

  it('warn about the age check with the date in that language', async () => {
    addSwedish();
    const email = await ageCheckEmail(
      {
        ...names,
        supabaseUrl: '',
        anonKey: '',
        workerKey: 'key',
        sender: { name: 'Example', email: 'help@example.test' },
        sendEmail: () => Promise.resolve(),
        readOverrides: () => Promise.resolve(new Map()),
      },
      {
        id: '1',
        kind: 'new_country',
        to: 'ana@example.test',
        language: 'sv',
        country_code: 'GB',
        last_day: '2027-01-06',
        can_send_proof: false,
      },
      'https://example.test',
    );
    expect(email.text).toContain('till 6 januari 2027');
  });

  it('answer a support request in English while the language has no emails', () => {
    const email = composeSupportEmail(
      {
        email_id: '1',
        kind: 'acknowledgement',
        to: 'ana@example.test',
        language: 'sv',
        both_languages: true,
        number: 7,
        subject: 'Hej',
        body: null,
        message_token: 'token',
        in_reply_to: null,
        has_account: false,
      },
      { en: (field) => `en:${field}` },
      {
        siteUrl: 'https://example.test',
        sender: { name: 'Example', email: 'help@example.test' },
      },
    );
    // One English body, not two.
    expect(email.text).not.toContain('— English —');
    expect(email.text).toContain('en:acknowledgementBody');
  });

  it('remind somebody to confirm in the language they chose', () => {
    addSwedish();
    const payload = {
      user: { email: 'ana@example.test', user_metadata: { locale: 'sv', country: 'SE' } },
      email_data: { token: '', token_hash: '', email_action_type: 'signup', site_url: '' },
    };
    expect(reminderLanguageOf(payload)).toBe('sv');
  });
});
