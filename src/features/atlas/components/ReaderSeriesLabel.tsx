/**
 * ReaderSeriesLabel: "From the series · The Salt Mine books" under a character or Story world
 * entry the whole series shares, on the reader's Atlas (story PREMIUM-2d). Readers see only the
 * series label; a book's own items carry none, so nothing is said twice. On a card that is
 * already a link the name is plain text; on the item's own page it links to the series page.
 * Who uses it: PublicCast, PublicWorld, PublicCharacter and PublicWorldEntry. What it calls:
 * ActionIcon.
 */
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';

import type { ReaderSeries } from '../api/publicPlan';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/** What the label needs. */
export interface ReaderSeriesLabelProps {
  /** The book's series, or null for a book in none. */
  series: ReaderSeries | null;
  /** True when the item belongs to the series. */
  fromSeries: boolean;
  /** True to make the series' name a link (never inside a card that is a link itself). */
  linksToSeries?: boolean;
}

/**
 * Renders the label.
 *
 * @returns the line, or nothing for a book's own item or a book in no series
 */
export function ReaderSeriesLabel({ series, fromSeries, linksToSeries }: ReaderSeriesLabelProps) {
  const { t } = useAtlasTranslation();
  if (!fromSeries || series === null) return null;
  return (
    <span
      data-series-label="series"
      className="inline-flex min-w-0 items-center gap-2 type-meta break-words text-ink-muted"
    >
      <ActionIcon name="books" size={14} />
      <span className="min-w-0">
        {t('series.items.fromSeries')} ·{' '}
        {linksToSeries === true ? (
          <Link to={`/series/${series.slug}`} className="underline">
            {series.name}
          </Link>
        ) : (
          series.name
        )}
      </span>
    </span>
  );
}
