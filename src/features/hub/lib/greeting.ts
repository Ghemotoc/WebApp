/**
 * greeting.ts: which part of the day a moment falls in, for Home's greeting (NEWLOOK-3, board
 * A01: "Evening, Lia.").
 *
 * The hour comes from this device's clock, because a greeting is about the member's own day.
 * Who calls it: HomeGreeting. What it calls: nothing.
 */

/** The three greetings Home knows. */
export type PartOfDay = 'morning' | 'afternoon' | 'evening';

/** The first hour of the afternoon and of the evening (12:00 and 18:00). */
const afternoonStartsAt = 12;
const eveningStartsAt = 18;
/** Before 05:00 it is still the evening before. */
const morningStartsAt = 5;

/**
 * The part of the day for a moment, on this device's clock.
 *
 * @param now - the moment
 * @returns 'morning' from 05:00, 'afternoon' from 12:00 and 'evening' from 18:00 until 05:00
 */
export function partOfDay(now: Date): PartOfDay {
  const hour = now.getHours();
  if (hour >= morningStartsAt && hour < afternoonStartsAt) return 'morning';
  if (hour >= afternoonStartsAt && hour < eveningStartsAt) return 'afternoon';
  return 'evening';
}
