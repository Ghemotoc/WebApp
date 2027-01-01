/**
 * useSignUpForm: the sign-up form's answers, its checks and sending it (stories S1-E2-01, S1-E2-02).
 *
 * Who calls it: SignUpForm (src/features/auth/components/).
 * A press before the Terms and the age rules have loaded waits for them (usePressWhenReady, S1-E2-35).
 * What it calls, in order, when the person presses "Join free":
 * 1. the form rules (src/schemas/signUp.ts): every field at once, so all problems show together;
 * 2. the leaked-password check (lib/passwordLeak.ts), for a password sign-up;
 * 3. api/signUp.ts → Supabase Auth → the sign-up trigger, which checks everything again.
 * Before any of that, the age rules (src/lib/birthDate.ts, src/lib/age-rules.ts): a date of birth
 * that makes the person under 13, or under 18 while adults_only is on, or too young for the
 * country of their connection (blocked under 16 in Australia, MARKETS-1), is refused; every answer is
 * cleared and nothing is sent ("We don't keep anything you typed", S1-E2-02). Since DOB-1 the age
 * is exact, from the full date of birth.
 * The country is the connection's, never asked (AUD-2; Robert, 12 Dec 2026, Terms of use 1.1).
 * "Continue with Google" (or Apple or Microsoft, S1-E2-09) runs the same checks except the email
 * and password, then leaves for the provider (api/socialSignIn.ts); the return page finishes it.
 * What it returns: the answers and a setter per field, the problems to show (translation keys),
 * the age outcome, whether it is sending, a failure or refusal, and the email the link went to.
 */
import { useState } from 'react';

import {
  ageOnDay,
  birthDateOutcome,
  readBirthDate,
  romanianDay,
  type BirthDateOutcome,
  type CalendarDay,
} from '@/lib/birthDate';
import { ageRuleOutcome, joiningAge, ruleFor, unknownRegion } from '@/lib/age-rules';
import { checkHandle } from '@/features/account/api/accountNames';
import type { HandleOutcome } from '@/features/account/lib/nameRules';
import { getSupabaseClient, type AppSupabaseClient } from '@/lib/supabase';
import { findSignUpProblems, type SignUpAnswers, type SignUpProblems } from '@/schemas/signUp';
import { trackEvent } from '@/lib/analytics/track';

import { signUp, SignUpError, type SignUpContext, type SignUpFailure } from '../api/signUp';
import { startSocialSignUp, type SocialProvider } from '../api/socialSignIn';
import { checkPasswordLeak } from '../lib/passwordLeak';

import { usePressWhenReady } from './usePressWhenReady';

/** What the form holds before it is checked. */
export type SignUpDraft = Omit<SignUpAnswers, 'acceptsTerms'> & { acceptsTerms: boolean };

/** An empty form, with a password chosen by default (as on the board). */
const emptyDraft: SignUpDraft = {
  method: 'password',
  email: '',
  handle: '',
  password: '',
  birthDay: '',
  birthMonth: '',
  birthYear: '',
  // '' until the person picks one: the country of the connection shows in its place.
  country: '',
  legalRegion: '',
  // No tick-box since the join layout of 12 Dec 2026: pressing "Join free", right under the
  // Terms line, is the agreement (LEGAL). Nothing is sent or recorded before that press.
  acceptsTerms: true,
  // Asked only while the waiting list is on (WAITLIST-1); news emails are never ticked for anyone.
  waitlistInterest: '',
  newsEmails: false,
};

/** The age outcomes that end sign-up; under_market_age is the chosen country's own (MARKETS-1). */
export type AgeRefusalReason =
  | Extract<BirthDateOutcome, 'under_13' | 'adults_only'>
  | 'under_market_age'
  // Joining from the UK, Australia or Brazil waits for the age check (DOB-1, board H16b).
  | 'age_check_country';

/** A refusal, with the country and age its message names (they outlive the cleared form). */
export interface SignUpRefusal {
  reason: AgeRefusalReason;
  country: string | null;
  /** The age below which nobody may join in that country (16 in Australia). */
  age: number;
}

/**
 * The draft with the country of the connection (the form has no country field since AUD-2).
 *
 * @param draft - the form's answers
 * @param hintCountry - the country of the connection, or null
 * @param hintRegion - its province or state, or null; unknown takes the country's strictest ages,
 *   as sign_up_region() in the database (REGION-1)
 * @returns the answers as they would be sent
 */
export function withCountryHint(
  draft: SignUpDraft,
  hintCountry: string | null,
  hintRegion: string | null = null,
): SignUpDraft {
  if (draft.country !== '') return draft;
  return { ...draft, country: hintCountry ?? '', legalRegion: hintRegion ?? unknownRegion };
}

/**
 * Whether joining from this country waits for the age check (DOB-1; as the database's
 * is_age_check_country_closed()).
 *
 * @param country - the connection's country, or null
 * @param context - the age-check countries and whether the check runs yet
 * @returns true when the country is on the list and the check isn't live
 */
export function isClosedAgeCheckCountry(
  country: string | null,
  context: Pick<SignUpContext, 'ageCheckCountries' | 'isAgeCheckLive'>,
): boolean {
  if (country === null || context.isAgeCheckLive) return false;
  return context.ageCheckCountries.includes(country.toUpperCase());
}

/**
 * Which refusal, if any, applies before anything is sent.
 *
 * @param ageOutcome - the product's own age rules' answer
 * @param answers - the form's answers, with the country filled in
 * @param context - the age rules by country and the age-check countries
 * @returns the refusal, or null when the form may be sent
 */
function refusalBeforeSending(
  ageOutcome: BirthDateOutcome,
  answers: SignUpDraft,
  context: SignUpContext,
): SignUpRefusal | null {
  const country = answers.country === '' ? null : answers.country;
  // The age-check countries first: closed to everyone until the check runs (DOB-1, H16b).
  if (isClosedAgeCheckCountry(country, context)) {
    return { reason: 'age_check_country', country, age: 0 };
  }
  if (ageOutcome === 'under_13' || ageOutcome === 'adults_only') {
    return { reason: ageOutcome, country, age: 13 };
  }
  if (ageOutcome !== 'ok') return null;
  // The connection country's own ages (MARKETS-1, S1-E2-22): blocked or under its minimum.
  const rule = ruleFor(context.ageRules, country, answers.legalRegion);
  const outcome = ageRuleOutcome(rule, exactAgeOf(answers));
  if (rule === undefined || (outcome !== 'blocked' && outcome !== 'under_minimum')) return null;
  return { reason: 'under_market_age', country, age: joiningAge(rule) };
}

/**
 * The date of birth the three boxes make, or null while they don't make a real day.
 *
 * @param answers - the form's answers
 * @returns the day, or null
 */
export function birthDateOf(answers: SignUpDraft): CalendarDay | null {
  return readBirthDate(answers.birthDay, answers.birthMonth, answers.birthYear, romanianDay());
}

/**
 * The exact age today, from the date of birth (DOB-1).
 *
 * @param answers - the form's answers
 * @returns the age in whole years, or null while the date isn't complete
 */
function exactAgeOf(answers: SignUpDraft): number | null {
  const birthDate = birthDateOf(answers);
  return birthDate === null ? null : ageOnDay(birthDate, romanianDay());
}

/**
 * What the age rules say about the date of birth chosen so far.
 *
 * @param answers - the form's answers
 * @param isAdultsOnly - the adults_only flag
 * @returns the outcome (see src/lib/birthDate.ts)
 */
function ageOutcomeOf(answers: SignUpDraft, isAdultsOnly: boolean): BirthDateOutcome {
  return birthDateOutcome(birthDateOf(answers), isAdultsOnly, romanianDay());
}

/**
 * Asks check_handle() about the username before sending. If the check can't be reached, the
 * sign-up goes on: the trigger checks again and refuses a username it doesn't allow.
 *
 * @param client - the shared Supabase client
 * @param handle - the username as typed
 * @returns 'ok', or the database's reason
 */
async function handleOutcomeBeforeSending(
  client: AppSupabaseClient,
  handle: string,
): Promise<HandleOutcome> {
  try {
    return await checkHandle(client, handle);
  } catch {
    return 'ok';
  }
}

/**
 * The form rules, plus the waiting list's question for someone who joins the list (WAITLIST-1):
 * "write, read or both" must be answered, so staff can let writers in first. Someone with an
 * invite code skips the queue, so they aren't asked.
 *
 * @param draft - the form's answers
 * @param context - the waiting list's switch
 * @returns the problems (an empty object when everything is fine)
 */
function problemsWithWaitlist(draft: SignUpDraft, context: SignUpContext): SignUpProblems {
  const problems = findSignUpProblems(draft);
  if (waitlistStateOf(context).joinsWaitlist && draft.waitlistInterest === '') {
    problems.waitlistInterest = 'signUp.errors.waitlistInterestMissing';
  }
  return problems;
}

/**
 * Sends the answers once they pass every check in the browser.
 *
 * @param draft - the form's answers
 * @param context - the invite, legal versions and language
 * @returns problems to show, or null when the sign-up went through
 */
async function sendSignUp(
  draft: SignUpDraft,
  context: SignUpContext,
): Promise<SignUpProblems | null> {
  // Step 1: the form rules, the date of birth and the waiting list's question included.
  const problems = problemsWithWaitlist(draft, context);
  if (Object.keys(problems).length > 0) return problems;
  // Step 2: a leaked password is refused here; if the check can't be reached, sign-up goes on.
  if (draft.method === 'password' && (await checkPasswordLeak(draft.password)) === 'leaked') {
    return { password: 'signUp.errors.passwordLeaked' };
  }
  // Step 3: the username's full check (taken, look-alikes, listed words), so a refusal shows
  // under the field instead of as a failed sign-up.
  const client = await getSupabaseClient();
  if (client === null) throw new SignUpError('unreachable');
  const handleOutcome = await handleOutcomeBeforeSending(client, draft.handle);
  if (handleOutcome !== 'ok') return { handle: handleOutcome };
  // Step 4: Supabase Auth and the sign-up trigger, which checks the username again.
  await signUp(client, draft as SignUpAnswers, context);
  // No properties: never who signed up (docs/analytics-events.md).
  trackEvent('sign_up_completed', {});
  return null;
}

/** An address that passes the email rule, for a provider sign-up, which has no email field. */
const providerEmailStandIn = 'provider.sign-up@example.com';

/**
 * Checks the answers a provider sign-up sends (everything but the email and password), then
 * leaves for the provider (S1-E2-09). The database checks them all again when the person is back.
 *
 * @param draft - the form's answers
 * @param context - the invite, legal versions and language
 * @param provider - Google, Apple or Microsoft
 * @returns problems to show, or null once the browser is on its way to the provider
 */
async function sendSocialSignUp(
  draft: SignUpDraft,
  context: SignUpContext,
  provider: SocialProvider,
): Promise<SignUpProblems | null> {
  // Step 1: the form rules, as for an emailed link, so no password is asked for.
  const problems = problemsWithWaitlist(
    { ...draft, method: 'link', email: providerEmailStandIn },
    context,
  );
  if (Object.keys(problems).length > 0) return problems;
  // Step 2: the username's full check, so a refusal shows under the field before leaving.
  const client = await getSupabaseClient();
  if (client === null) throw new SignUpError('unreachable');
  const handleOutcome = await handleOutcomeBeforeSending(client, draft.handle);
  if (handleOutcome !== 'ok') return { handle: handleOutcome };
  // Step 3: keep the answers in this tab and go to the provider.
  await startSocialSignUp(client, provider, draft, context);
  return null;
}

/**
 * Whether the form asks the waiting list's question, and whether this sign-up joins the list
 * (WAITLIST-1). Someone with an invite code skips the queue, so they never join it.
 *
 * @param context - the loaded context, or null while it loads
 * @returns isWaitlistOn (the list is on) and joinsWaitlist (no code: the form asks "write, read
 *   or both" and the confirmation step says "You're on the list")
 */
function waitlistStateOf(context: SignUpContext | null) {
  const isWaitlistOn = context?.isWaitlistOn ?? false;
  return { isWaitlistOn, joinsWaitlist: isWaitlistOn && context?.inviteCode === null };
}

/** What the page loads for the form (SignUpPage's useSignUpContext). */
export interface LoadedSignUp {
  /** The invite, the legal versions and the language, or null while they load. */
  context: SignUpContext | null;
  /** True when the Terms or the Privacy notice couldn't be loaded. */
  legalFailed: boolean;
  /** Loads the two documents again. */
  retryLegal: () => Promise<unknown>;
}

/** Which button was pressed: "Join free" or a provider's. */
type SignUpWay = 'form' | { provider: SocialProvider };

/**
 * The typed answers and their problems, with setField, which changes one answer and clears that
 * field's problem (split out of useSignUpForm to keep it short).
 *
 * @returns draft, setAnswers, problems, setProblems and setField
 */
function useDraftAnswers() {
  const [draft, setAnswers] = useState<SignUpDraft>(emptyDraft);
  const [problems, setProblems] = useState<SignUpProblems>({});
  function setField<Field extends keyof SignUpDraft>(field: Field, value: SignUpDraft[Field]) {
    setAnswers((current) => ({ ...current, [field]: value }));
    setProblems((current) => ({ ...current, [field]: undefined }));
  }
  return { draft, setAnswers, problems, setProblems, setField };
}

/**
 * Sends the answers the way that was pressed.
 *
 * @param way - "Join free" or a provider's button
 * @param draft - the form's answers
 * @param context - the invite, legal versions and language
 * @returns problems to show, or null when it went through
 */
function sendByWay(way: SignUpWay, draft: SignUpDraft, context: SignUpContext) {
  if (way === 'form') return sendSignUp(draft, context);
  return sendSocialSignUp(draft, context, way.provider);
}

/**
 * The form's state and actions.
 *
 * @param loaded - what the page loads for the form, and how to load it again
 * @param isAdultsOnly - the adults_only flag (on in March)
 * @returns answers (with the country of the connection (never asked, AUD-2)), setField, the age
 *   rule of the connection's country, all the rules, problems, ageOutcome, exactAge, submit, continueWith, isSending, failure,
 *   refusal and sentTo
 */
export function useSignUpForm(loaded: LoadedSignUp, isAdultsOnly: boolean) {
  const { context } = loaded;
  const { draft, setAnswers, problems, setProblems, setField } = useDraftAnswers();
  const answers = withCountryHint(draft, context?.country ?? null, context?.region ?? null);
  const ageRules = context?.ageRules ?? [];
  const ageRule = ruleFor(ageRules, answers.country || null, answers.legalRegion);
  const [isSending, setIsSending] = useState(false);
  const [failure, setFailure] = useState<SignUpFailure | null>(null);
  const [sentTo, setSentTo] = useState<string | null>(null);
  const [refusal, setRefusal] = useState<SignUpRefusal | null>(null);
  const ageOutcome = ageOutcomeOf(answers, isAdultsOnly);
  const exactAge = exactAgeOf(answers); // null until the date is complete (DOB-1)

  /**
   * Runs the age rules, then sends the answers; shows the problems, or what comes next.
   *
   * @param way - which button was pressed
   */
  async function checkThenSend(way: SignUpWay) {
    if (context === null || isSending) return;
    // The age rules first, the connection country's own ages included: a refusal clears every answer
    // and sends nothing.
    const tooYoung = refusalBeforeSending(ageOutcome, answers, context);
    if (tooYoung !== null) {
      setAnswers(emptyDraft);
      setRefusal(tooYoung);
      return;
    }
    setIsSending(true);
    setFailure(null);
    try {
      const found = await sendByWay(way, answers, context);
      if (found !== null) setProblems(found);
      // "Check your email" follows the form; after a provider's button the browser is already leaving.
      else if (way === 'form') setSentTo(answers.email);
    } catch (error) {
      setFailure(error instanceof SignUpError ? error.failure : 'unreachable');
    } finally {
      setIsSending(false);
    }
  }
  const { press, isWaiting } = usePressWhenReady<SignUpWay>({
    isReady: context !== null,
    hasFailed: loaded.legalFailed,
    retry: loaded.retryLegal,
    onGo: (way) => void checkThenSend(way),
  });

  return {
    answers,
    setField,
    ageRule,
    ageRules,
    problems,
    ageOutcome,
    exactAge,
    /** "Join free": checks and sends the form. */
    submit: () => press('form'),
    /** "Continue with …": checks the answers and leaves for the provider (S1-E2-09). */
    continueWith: (provider: SocialProvider) => press({ provider }),
    isSending: isSending || isWaiting,
    failure,
    refusal,
    sentTo,
    ...waitlistStateOf(context),
  };
}
