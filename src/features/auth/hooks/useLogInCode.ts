/**
 * useLogInCode: the "Type the code" card's state (SOCIAL-2, boards H05c and H05d): the six
 * digits, the last try's result and "Send a new code".
 *
 * Who calls it: LogInCodeStep. What it calls: api/signIn.ts (verifyLogInCode, sendLogInCode).
 * Pasting or typing the sixth digit logs in at once (board H05c), so there is no extra press.
 */
import { useState } from 'react';

import { getSupabaseClient } from '@/lib/supabase';

import { sendLogInCode, verifyLogInCode, type LogInCodeResult } from '../api/signIn';
import { codeDigits, isCodePastLifetime, logInCodeLength } from '../lib/logInCode';

/** What the card shows after a try: a code result, or a broken connection. */
export type LogInCodeMessage = LogInCodeResult | { kind: 'unreachable' } | { kind: 'code_missing' };

/** What the hook needs from the page. */
export interface LogInCodeOptions {
  /** The address the code went to. */
  email: string;
  /** When the code went (milliseconds since 1970). */
  sentAt: number;
  /** Called when a new code has gone, with the moment it went. */
  onResent: (sentAt: number) => void;
}

/**
 * Holds the code card.
 *
 * @returns the digits, the message, whether a call is running and the actions
 */
export function useLogInCode({ email, sentAt, onResent }: LogInCodeOptions) {
  const [code, setCode] = useState('');
  const [message, setMessage] = useState<LogInCodeMessage | null>(null);
  const [isBusy, setIsBusy] = useState(false);

  /**
   * Checks six digits with Supabase Auth.
   *
   * @param digits - the code to check
   */
  async function verify(digits: string) {
    if (digits.length < logInCodeLength) return setMessage({ kind: 'code_missing' });
    setIsBusy(true);
    try {
      const client = await getSupabaseClient();
      if (client === null) return setMessage({ kind: 'unreachable' });
      const result = await verifyLogInCode(
        client,
        email,
        digits,
        isCodePastLifetime(sentAt, Date.now()),
      );
      // An expired code is cleared, so the next one starts from empty boxes (board H05d).
      if (result.kind === 'expired_code') setCode('');
      setMessage(result);
    } catch {
      setMessage({ kind: 'unreachable' });
    } finally {
      setIsBusy(false);
    }
  }

  /**
   * Takes what was typed or pasted; the sixth digit sends the code at once.
   *
   * @param typed - the field's text
   */
  function changeCode(typed: string) {
    const digits = codeDigits(typed);
    const wasComplete = code.length === logInCodeLength;
    setCode(digits);
    if (!wasComplete && digits.length === logInCodeLength && !isBusy) void verify(digits);
  }

  /** "Send a new code": a new email, which cancels the old code (Supabase keeps only the newest). */
  async function resend() {
    setIsBusy(true);
    try {
      const client = await getSupabaseClient();
      if (client === null) return setMessage({ kind: 'unreachable' });
      const outcome = await sendLogInCode(client, email);
      if (outcome === 'too_many_attempts') return setMessage({ kind: 'too_many_attempts' });
      setCode('');
      setMessage(null);
      onResent(Date.now());
    } catch {
      setMessage({ kind: 'unreachable' });
    } finally {
      setIsBusy(false);
    }
  }

  return { code, message, isBusy, changeCode, logIn: () => verify(code), resend };
}
