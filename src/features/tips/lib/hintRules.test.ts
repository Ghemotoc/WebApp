/**
 * Tests for hintRules: every show and stop rule of the tips for new members (board A16; the
 * Build tab's tests: day 15 and the three-visit limit included).
 */
import { describe, expect, it } from 'vitest';

import type { MemberHints } from '../api/memberHints';

import { daysBetween, isHintDue, isHomeBoxDue, shouldCountToday } from './hintRules';

/**
 * A member's tips with the parts a test changes.
 *
 * @param change - what differs from a member who joined today
 * @returns the state
 */
function stateWith(change: Partial<MemberHints> = {}): MemberHints {
  return {
    isShown: true,
    isStaff: false,
    joinedOn: '2027-01-01',
    today: '2027-01-01',
    hints: {},
    ...change,
  };
}

describe('the Home box', () => {
  it('shows on the joining day and on day 14', () => {
    expect(isHomeBoxDue(stateWith())).toBe(true);
    expect(isHomeBoxDue(stateWith({ today: '2027-01-14' }))).toBe(true);
  });

  it('stops for good on day 15', () => {
    expect(isHomeBoxDue(stateWith({ today: '2027-01-15' }))).toBe(false);
  });

  it('stops for good once Hide these tips was pressed', () => {
    const hints = { home_tips: { timesShown: 0, lastShownOn: null, isClosed: true } };
    expect(isHomeBoxDue(stateWith({ hints }))).toBe(false);
  });

  it('never shows to staff or while the switch is off', () => {
    expect(isHomeBoxDue(stateWith({ isStaff: true }))).toBe(false);
    expect(isHomeBoxDue(stateWith({ isShown: false }))).toBe(false);
  });

  it('counts days across a change of clocks', () => {
    expect(daysBetween('2027-03-27', '2027-03-29')).toBe(2);
  });
});

describe('a hint in place', () => {
  it('shows the first time', () => {
    expect(isHintDue(stateWith(), 'read_genres')).toBe(true);
    expect(shouldCountToday(stateWith(), 'read_genres')).toBe(true);
  });

  it('shows again on the next visit while unanswered, at most three visits', () => {
    const twice = { read_genres: { timesShown: 2, lastShownOn: '2026-12-30', isClosed: false } };
    expect(isHintDue(stateWith({ hints: twice }), 'read_genres')).toBe(true);
    const thrice = { read_genres: { timesShown: 3, lastShownOn: '2026-12-31', isClosed: false } };
    expect(isHintDue(stateWith({ hints: thrice }), 'read_genres')).toBe(false);
  });

  it('keeps showing on the third day itself, counted once', () => {
    const today = { read_genres: { timesShown: 3, lastShownOn: '2027-01-01', isClosed: false } };
    expect(isHintDue(stateWith({ hints: today }), 'read_genres')).toBe(true);
    expect(shouldCountToday(stateWith({ hints: today }), 'read_genres')).toBe(false);
  });

  it('stops for good after Got it', () => {
    const closed = { comment_box: { timesShown: 1, lastShownOn: '2027-01-01', isClosed: true } };
    expect(isHintDue(stateWith({ hints: closed }), 'comment_box')).toBe(false);
  });

  it('shows to members who joined long ago, but never to staff', () => {
    expect(isHintDue(stateWith({ joinedOn: '2025-05-01' }), 'profile_safety')).toBe(true);
    expect(isHintDue(stateWith({ isStaff: true }), 'profile_safety')).toBe(false);
  });
});
