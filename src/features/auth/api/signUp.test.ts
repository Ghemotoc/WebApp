/**
 * Tests for the sign-up data the trigger reads (api/signUp.ts), with the waiting list's part
 * (WAITLIST-1).
 */
import { describe, expect, it } from 'vitest';

import { signUpData, type SignUpContext, type SignUpDataAnswers } from './signUp';

/** A form's answers with the waiting list's question answered. */
const answers: SignUpDataAnswers = {
  birthDay: '4',
  birthMonth: '3',
  birthYear: '1990',
  handle: 'new.writer',
  waitlistInterest: 'read',
  newsEmails: false,
};

/** What else the form sends; the switch and the code vary by test. */
function contextWith(isWaitlistOn: boolean, inviteCode: string | null): SignUpContext {
  return {
    inviteCode,
    termsVersionId: 'terms',
    privacyVersionId: 'privacy',
    locale: 'en',
    signupToken: null,
    signupRegionToken: null,
    signupIpToken: null,
    country: null,
    region: null,
    ageRules: [],
    isWaitlistOn,
    ageCheckCountries: [],
    isAgeCheckLive: false,
  };
}

describe('signUpData', () => {
  it('sends the full date of birth as the database writes it, and no year alone (DOB-1)', () => {
    const data = signUpData(answers, contextWith(false, 'GOOD'));
    expect(data).toMatchObject({ birth_date: '1990-03-04' });
    expect(data).not.toHaveProperty('birth_year');
  });

  it('sends no typed country: the database reads the connection’s signed token (AUD-2)', () => {
    const data = signUpData(answers, contextWith(false, 'GOOD'));
    expect(data).not.toHaveProperty('country');
    expect(data).not.toHaveProperty('legal_region');
    expect(data).toHaveProperty('signup_context', null);
  });

  it('sends the signed province or state, so its own ages apply (REGION-1)', () => {
    const context = { ...contextWith(false, 'GOOD'), signupRegionToken: 'r1.CA.QC.1.abc' };
    expect(signUpData(answers, context)).toHaveProperty('signup_region', 'r1.CA.QC.1.abc');
  });

  it('sends nothing about the waiting list while it is off', () => {
    const data = signUpData(answers, contextWith(false, 'GOOD'));
    expect(data).not.toHaveProperty('waitlist_interest');
    expect(data).not.toHaveProperty('joins_waitlist');
  });

  it('sends the answer, the news choice and that the person joins the list without a code', () => {
    expect(signUpData(answers, contextWith(true, null))).toMatchObject({
      waitlist_interest: 'read',
      news_emails: 'false',
      joins_waitlist: true,
    });
  });

  it('says a person with a code doesn’t join the list, so the email isn’t "You’re on the list"', () => {
    expect(signUpData(answers, contextWith(true, 'GOOD'))).toMatchObject({ joins_waitlist: false });
  });
});
