/**
 * Reads the numbers a writer types in the timer's panel (story S1-E3-30, board D29c).
 *
 * Who uses it: TimerPanel. What it calls: nothing.
 */

/** The longest countdown, in minutes. */
const MAXIMUM_MINUTES = 180;

/** A whole number made of digits only, or null. */
function wholeNumber(typed: string): number | null {
  const text = typed.trim();
  return /^\d+$/.test(text) ? Number(text) : null;
}

/**
 * The countdown's minutes.
 *
 * @param typed - the field's text
 * @returns 1 to 180, or null when the field is empty or wrong
 */
export function readMinutes(typed: string): number | null {
  const minutes = wholeNumber(typed);
  return minutes !== null && minutes >= 1 && minutes <= MAXIMUM_MINUTES ? minutes : null;
}

/**
 * The word target, which may stay empty (Robert, 31 Dec 2026: the target "is optional").
 *
 * @param typed - the field's text
 * @returns the target, null when the field is empty, or 'wrong'
 */
export function readWordTarget(typed: string): number | null | 'wrong' {
  if (typed.trim() === '') return null;
  const target = wholeNumber(typed);
  return target !== null && target >= 1 ? target : 'wrong';
}
