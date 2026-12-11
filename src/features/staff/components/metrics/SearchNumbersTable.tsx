/**
 * SearchNumbersTable: "Searches that found nothing" on the staff Metrics page (SEARCH-2e).
 *
 * A line with this week's share of searches that found nothing, then one row a week, newest
 * first: searches, how many found nothing, the share, and how many used a corrected spelling or
 * had filters read from their words. No board draws it: it takes the Reports by tier card's shape
 * (docs/board-fixes.md) until the staff pages are redrawn (NEWLOOK-14).
 * Who shows it: MetricsOverviewSections. What it calls: useSearchMeasures().
 */
import { useTranslation } from 'react-i18next';

import { Notice } from '@/components/ui/Notice';
import { dateLocaleFor } from '@/lib/romania-time';

import { percentOf, type SearchWeek } from '../../api/searchMeasures';
import { useSearchMeasures } from '../../hooks/useSearchMeasures';

import { MetricsCard } from './MetricsCard';
import { TierRows } from './TierNumbersTable';

/** The table's columns, in order. */
const columns = ['week', 'searches', 'foundNothing', 'share', 'correction', 'filters'] as const;

/**
 * The line over the table: this week's share, or that nothing is counted yet.
 *
 * @param latest - the newest week, if any
 * @returns the line's words
 */
function useLatestLine(latest: SearchWeek | undefined): string {
  const { t } = useTranslation('staff');
  if (latest === undefined) return t('metrics.search.none');
  const share = percentOf(latest.foundNothing, latest.searches) ?? 0;
  return t('metrics.search.latest', {
    share,
    nothing: latest.foundNothing,
    searches: latest.searches,
  });
}

/**
 * Renders the card, a wait line or the error.
 *
 * @returns the card
 */
export function SearchNumbersTable() {
  const { t, i18n } = useTranslation('staff');
  const { weeks, failed } = useSearchMeasures();
  const latestLine = useLatestLine(weeks?.[0]);
  const dates = new Intl.DateTimeFormat(dateLocaleFor(i18n.language), {
    day: 'numeric',
    month: 'short',
  });
  const cellsOf = (week: SearchWeek) => {
    const share = percentOf(week.foundNothing, week.searches);
    return [
      dates.format(new Date(`${week.weekStart}T12:00:00`)),
      String(week.searches),
      String(week.foundNothing),
      share === null ? '' : `${share}%`,
      String(week.withCorrection),
      String(week.withFilters),
    ];
  };
  return (
    <MetricsCard
      headingId="metrics-search"
      eyebrow={t('metrics.search.eyebrow')}
      heading={t('metrics.search.heading')}
      intro={t('metrics.search.intro')}
    >
      {failed && <Notice tone="error">{t('metrics.search.unreachable')}</Notice>}
      {!failed && weeks === null && <p className="m-0 text-ink-muted">{t('metrics.loading')}</p>}
      {weeks !== null && <p className="m-0 type-heading text-ink-heading">{latestLine}</p>}
      {weeks !== null && weeks.length > 0 && (
        <TierRows
          headings={columns.map((column) => t(`metrics.search.columns.${column}`))}
          rows={weeks.map((week) => ({ key: week.weekStart, cells: cellsOf(week) }))}
        />
      )}
    </MetricsCard>
  );
}
