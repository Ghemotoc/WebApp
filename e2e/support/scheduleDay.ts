/**
 * A day to schedule a chapter for, in the browser tests (story S1-E1-16).
 *
 * A chapter may be scheduled up to a year ahead. "1 January next year" is such a day on every day
 * but 1 January itself, when 09:30 a year later is a few hours too far, so the tests turned red for
 * that one day. In January the day is 1 February instead.
 * Who calls it: epic-s1-e3.spec.ts and publish.spec.ts. What it calls: nothing.
 */

/** A day for the day field, and the way the page writes it in English. */
export interface ScheduleDay {
  /** "2028-01-01", as a date field takes it. */
  isoDay: string;
  /** "1 January", as the page says it. */
  dayAndMonth: string;
}

/**
 * The first of a winter month that is still to come and less than a year away. Winter, so the
 * tests can count on Stockholm being one hour ahead of UTC.
 *
 * @returns 1 February this year while it is January, and 1 January next year from February on
 */
export function dayToSchedule(): ScheduleDay {
  const today = new Date();
  const year = today.getUTCFullYear();
  const isJanuary = today.getUTCMonth() === 0;
  return isJanuary
    ? { isoDay: `${year}-02-01`, dayAndMonth: '1 February' }
    : { isoDay: `${year + 1}-01-01`, dayAndMonth: '1 January' };
}
