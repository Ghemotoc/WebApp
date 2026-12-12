/**
 * logInCode: the numbers behind "Email me a code" (SOCIAL-2, boards H05b to H05d).
 *
 * Who reads it: useLogInCode, useSecondsLeft's callers, LogInCodeStep and LogInLinkSent.
 * The lifetime is Supabase Auth's one email code setting (otp_expiry in supabase/config.toml and
 * the hosted Email OTP Expiration). It is shared with the sign-up confirmation link, so it stays
 * at an hour rather than the board's 10 minutes (docs/board-fixes.md, SOCIAL-2).
 */

/** How long a log-in code or link works, in seconds. */
export const logInCodeLifetimeSeconds = 3600;

/** How long "Send a new code" and "Send it again" wait after a send, in seconds (board H05b). */
export const resendWaitSeconds = 60;

/** How many digits a log-in code has (otp_length in supabase/config.toml). */
export const logInCodeLength = 6;

/**
 * Keeps only the digits of what was typed or pasted, at most six ("481 907" becomes "481907").
 *
 * @param typed - the field's text
 * @returns up to six digits
 */
export function codeDigits(typed: string): string {
  return typed.replace(/\D/g, '').slice(0, logInCodeLength);
}

/**
 * Whether a code sent at that moment is past its lifetime now.
 *
 * @param sentAtMs - when the code was sent (milliseconds since 1970)
 * @param nowMs - now, in the same unit
 * @returns true once the lifetime has passed
 */
export function isCodePastLifetime(sentAtMs: number, nowMs: number): boolean {
  return nowMs - sentAtMs > logInCodeLifetimeSeconds * 1000;
}

/**
 * Writes seconds as m:ss for "Send a new code in 0:42".
 *
 * @param seconds - whole seconds left
 * @returns the time, such as "0:42"
 */
export function minutesAndSeconds(seconds: number): string {
  const minutes = Math.floor(seconds / 60);
  const rest = seconds % 60;
  return `${minutes}:${String(rest).padStart(2, '0')}`;
}
