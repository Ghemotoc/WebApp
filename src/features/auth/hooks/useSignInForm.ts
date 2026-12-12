/**
 * useSignInForm: the log-in form's answers, its result and the ways to log in by email (story
 * S1-E2-05; board 2.2; "Email me a code", SOCIAL-2, boards H05 to H05d).
 *
 * Who calls it: SignInPage. What it calls: api/signIn.ts (signInWithPassword, sendLogInLink,
 * sendLogInCode).
 * The card has three steps: the form, "Check your email" after a link (H05b) and "Type the code"
 * after a code (H05c). After a successful log-in the page goes home; the database decides what
 * the person may do there.
 */
import { useState } from 'react';

import { getSupabaseClient } from '@/lib/supabase';

import { sendLogInCode, sendLogInLink, signInWithPassword, type SignInResult } from '../api/signIn';

/** What the form shows after a try. */
export type SignInMessage =
  SignInResult | { kind: 'email_missing' } | { kind: 'password_missing' } | { kind: 'unreachable' };

/** Which card shows: the form, "Check your email" (H05b) or "Type the code" (H05c). */
export type SignInStep = 'form' | 'link_sent' | 'code';

/** The shared client, once it has loaded. */
type Client = NonNullable<Awaited<ReturnType<typeof getSupabaseClient>>>;

/**
 * Holds the log-in form.
 *
 * @returns the answers, the message, the step, when the last email went and the actions
 */
export function useSignInForm() {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [message, setMessage] = useState<SignInMessage | null>(null);
  const [isBusy, setIsBusy] = useState(false);
  const [step, setStep] = useState<SignInStep>('form');
  // When the last link or code went (milliseconds since 1970): the resend wait counts from it.
  const [sentAt, setSentAt] = useState<number | null>(null);

  /**
   * Runs one call with the shared client, turning a broken connection into a message.
   *
   * @param action - the call
   */
  async function run(action: (client: Client) => Promise<SignInMessage | null>) {
    setIsBusy(true);
    try {
      const client = await getSupabaseClient();
      setMessage(client === null ? { kind: 'unreachable' } : await action(client));
    } catch {
      setMessage({ kind: 'unreachable' });
    } finally {
      setIsBusy(false);
    }
  }

  /** "Log in": both fields are needed; the rest is Supabase's answer. */
  async function logIn() {
    if (email.trim() === '') return setMessage({ kind: 'email_missing' });
    if (password === '') return setMessage({ kind: 'password_missing' });
    await run((client) => signInWithPassword(client, email, password));
  }

  /**
   * Emails the log-in email and moves to the step that goes with it. Only the email is needed;
   * the password may stay empty (board H05).
   *
   * @param nextStep - 'link_sent' for "Email me a link", 'code' for "Email me a code"
   */
  async function emailMe(nextStep: Exclude<SignInStep, 'form'>) {
    if (email.trim() === '') return setMessage({ kind: 'email_missing' });
    const send = nextStep === 'code' ? sendLogInCode : sendLogInLink;
    await run(async (client) => {
      const outcome = await send(client, email);
      if (outcome === 'too_many_attempts') return { kind: 'too_many_attempts' };
      // Sent (or no such account, which looks the same): show the next card.
      setSentAt(Date.now());
      setStep(nextStep);
      return null;
    });
  }

  /**
   * Moves to another card without sending anything: the log-in email carries both the link and
   * the code, so "Use a code instead" and "Email me a link instead" need no new email.
   *
   * @param nextStep - the card to show; 'form' is "Back to log in"
   */
  function showStep(nextStep: SignInStep) {
    setMessage(null);
    setStep(nextStep);
  }

  return {
    email,
    setEmail,
    password,
    setPassword,
    message,
    isBusy,
    step,
    sentAt,
    logIn,
    emailLink: () => emailMe('link_sent'),
    emailCode: () => emailMe('code'),
    showStep,
    noteResent: setSentAt,
  };
}
