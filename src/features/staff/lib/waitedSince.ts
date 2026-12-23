/**
 * waitedSince: how long a first piece has waited for a comment (story S1-E15-08).
 *
 * Who calls it: components/metrics/FirstPiecesSection.tsx. What it calls: timeAgo, for the first
 * day only: timeAgo says "last week" from 7 days on, and this list needs to tell 7 days from 13.
 */
import { timeAgo } from '@/features/comments/lib/timeAgo';

const dayInMilliseconds = 24 * 60 * 60 * 1000;

/**
 * Tells how long ago a piece came out, in days once a day has passed.
 *
 * @param isoDate - when it came out, as the database sends it
 * @param language - the interface language
 * @param now - the time to count from (the current time; a test passes its own)
 * @returns for example "5 hours ago", "yesterday" or "12 days ago"
 */
export function waitedSince(isoDate: string, language: string, now: Date = new Date()): string {
  const days = Math.floor((now.getTime() - new Date(isoDate).getTime()) / dayInMilliseconds);
  if (days < 1) return timeAgo(isoDate, language, now);
  return new Intl.RelativeTimeFormat(language, { numeric: 'auto' }).format(-days, 'day');
}
