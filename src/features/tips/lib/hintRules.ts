/**
 * hintRules: when a tip for new members shows (board A16; the Build tab of the doc "Content: tips
 * for new members", approved by Robert on 5 Dec 2026).
 *
 * - The Home box shows from day 1 to day 14 after the account was made, until Hide these tips;
 *   on day 15 it stops for good.
 * - A hint shows on a visit (a day, Romania time) while it is open; shown and never answered, it
 *   shows again on the next visit, at most three visits, then stops for good.
 * - Nothing shows while staff have the tips switched off, or to a staff account.
 * Who calls it: hooks/useMemberHints.ts. Pure functions, tested in hintRules.test.ts.
 */
import type { HintState, InPlaceHintKey, MemberHints } from '../api/memberHints';

/** The Home box's last day: day 14 after the account was made (day 1 is the joining day). */
export const homeBoxLastDay = 14;

/** The most days a hint shows without an answer. */
export const mostHintDays = 3;

/**
 * Whole days from one YYYY-MM-DD day to another (both Romania days from the database).
 *
 * @param from - the earlier day
 * @param to - the later day
 * @returns the number of days between them, or null when a day can't be read
 */
export function daysBetween(from: string, to: string): number | null {
  // Both days are read at midnight UTC, so a change of clocks never adds or loses an hour.
  const fromTime = Date.parse(`${from}T00:00:00Z`);
  const toTime = Date.parse(`${to}T00:00:00Z`);
  if (Number.isNaN(fromTime) || Number.isNaN(toTime)) return null;
  return Math.round((toTime - fromTime) / 86_400_000);
}

/**
 * Whether the tips may show at all: the switch is on and the account isn't staff.
 *
 * @param state - the member's tips
 * @returns true when tips may show
 */
export function mayShowTips(state: MemberHints): boolean {
  return state.isShown && !state.isStaff;
}

/**
 * Whether the Home box shows today.
 *
 * @param state - the member's tips
 * @returns true from day 1 to day 14, while the box is open
 */
export function isHomeBoxDue(state: MemberHints): boolean {
  if (!mayShowTips(state) || state.joinedOn === null) return false;
  if (state.hints.home_tips?.isClosed === true) return false;
  const daysSinceJoining = daysBetween(state.joinedOn, state.today);
  if (daysSinceJoining === null) return false;
  // Day 1 is the joining day itself, so day 14 is 13 days later.
  const dayNumber = daysSinceJoining + 1;
  return dayNumber >= 1 && dayNumber <= homeBoxLastDay;
}

/**
 * Whether one hint's state still lets it show today.
 *
 * @param hint - the hint's state, or undefined when it never showed
 * @param today - today (YYYY-MM-DD)
 * @returns true while it is open and has days left (a day already counted today still shows)
 */
export function isHintStateDue(hint: HintState | undefined, today: string): boolean {
  if (hint === undefined) return true;
  if (hint.isClosed) return false;
  if (hint.lastShownOn === today) return true;
  return hint.timesShown < mostHintDays;
}

/**
 * Whether a hint in place shows today.
 *
 * @param state - the member's tips
 * @param key - which hint
 * @returns true when the switch allows it and the hint has days left
 */
export function isHintDue(state: MemberHints, key: InPlaceHintKey): boolean {
  return mayShowTips(state) && isHintStateDue(state.hints[key], state.today);
}

/**
 * Whether showing a hint now adds a day to its count (once a day).
 *
 * @param state - the member's tips
 * @param key - which hint
 * @returns true when today isn't counted yet
 */
export function shouldCountToday(state: MemberHints, key: InPlaceHintKey): boolean {
  return state.hints[key]?.lastShownOn !== state.today;
}
