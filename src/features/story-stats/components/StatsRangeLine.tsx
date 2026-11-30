/**
 * StatsRangeLine: the quiet line under the Story stats choices that says which days the numbers
 * cover, and with which days they are compared ("31 Oct to 29 Nov 2026, compared with 1 to 30
 * Oct"; board D22). Story PREMIUM-4.
 * Who uses it: StatsFilters. What it calls: lib/statsPeriods and formatLocalDate.
 */
import { formatLocalDate } from '@/lib/local-time';

import { periodBefore, type StatsDays } from '../lib/statsPeriods';
import { useStoryStatsTranslation } from '../registerStoryStatsTranslations';

/**
 * Renders the line.
 *
 * @param days - the period, or null while two dates are incomplete
 * @param isComparing - true when the totals are compared with the period before
 * @returns the line, or nothing without a period
 */
export function StatsRangeLine({
  days,
  isComparing,
}: {
  days: StatsDays | null;
  isComparing: boolean;
}) {
  const { t, i18n } = useStoryStatsTranslation();
  if (days === null) return null;
  // Noon UTC is the same calendar day everywhere in Europe, so the dates read as Romanian days.
  const write = (day: string) =>
    formatLocalDate(new Date(`${day}T12:00:00Z`), i18n.language, 'UTC');
  const before = periodBefore(days);
  const text = isComparing
    ? t('filters.rangeCompared', {
        first: write(days.firstDay),
        last: write(days.lastDay),
        beforeFirst: write(before.firstDay),
        beforeLast: write(before.lastDay),
      })
    : t('filters.range', { first: write(days.firstDay), last: write(days.lastDay) });
  return <p className="m-0 type-meta text-ink-muted">{text}</p>;
}
