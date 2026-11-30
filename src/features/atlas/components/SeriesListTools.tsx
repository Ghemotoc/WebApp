/**
 * SeriesListTools: above a list in a book's Atlas when the book is in a series (story PREMIUM-2b,
 * board E42): the filter ("Everyone in this book", "From the series", "This book only") and the
 * line that counts both kinds ("8 characters: 5 from The Salt Mine books, 3 only in this book. A
 * change to a series character shows in every book.").
 * Nothing shows while the list is empty.
 * Who uses it: CharactersPage, BiblePage and IdeasPage, which keep the filter's choice and narrow
 * their lists with lib/seriesFilter.ts. What it calls: SegmentedControl.
 */
import { SegmentedControl } from '@/components/ui/SegmentedControl';

import { countBySeries, type SeriesFilter, type SeriesSortable } from '../lib/seriesFilter';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/** Which list it sits over, for the words of the filter and the line. */
export type SeriesListKind = 'characters' | 'entries' | 'ideas';

/** The count line's key for each list. */
const summaryKeys: Record<SeriesListKind, string> = {
  characters: 'series.items.summaryCharacters',
  entries: 'series.items.summaryEntries',
  ideas: 'series.items.summaryIdeas',
};

/** What the tools need. */
export interface SeriesListToolsProps {
  kind: SeriesListKind;
  /** The series' name, for the count line. */
  seriesName: string;
  /** Every item of the list, before the filter. */
  items: readonly SeriesSortable[];
  filter: SeriesFilter;
  onFilterChange: (filter: SeriesFilter) => void;
}

/**
 * Renders the filter and the count line.
 *
 * @returns the two, one under the other
 */
export function SeriesListTools({
  kind,
  seriesName,
  items,
  filter,
  onFilterChange,
}: SeriesListToolsProps) {
  const { t } = useAtlasTranslation();
  const counts = countBySeries(items);
  // An empty list has nothing to filter or count yet.
  if (counts.total === 0) return null;
  // "Everyone" fits people; Story world entries and ideas say "Everything".
  const allLabel =
    kind === 'characters' ? t('series.items.filter.allCharacters') : t('series.items.filter.all');
  return (
    <div className="flex min-w-0 flex-col gap-3">
      <SegmentedControl
        legend={t('series.items.filter.legend')}
        isLegendVisible={false}
        name={`atlas-series-filter-${kind}`}
        options={[
          { value: 'all', label: allLabel },
          { value: 'fromSeries', label: t('series.items.filter.fromSeries') },
          { value: 'bookOnly', label: t('series.items.filter.bookOnly') },
        ]}
        value={filter}
        onChange={onFilterChange}
      />
      <p className="m-0 type-meta">
        {t(summaryKeys[kind], {
          count: counts.total,
          fromSeries: counts.fromSeries,
          own: counts.own,
          name: seriesName,
        })}
      </p>
    </div>
  );
}
