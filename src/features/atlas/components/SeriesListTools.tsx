/**
 * SeriesListTools: above a list in a book's Atlas when the book is in a series (story PREMIUM-2b,
 * board E42): the filter ("Everyone in this book", "From the series", "This book only") and the
 * line beside it that counts both kinds ("8 characters: 5 from The Salt Mine books, 3 only in this
 * book."); SeriesListNote, under the list, says what a series item means ("A change to a series
 * character shows in every book. Readers see …"; NEWLOOK-8b moved it there, as board E42 draws it).
 * Nothing shows while the list is empty.
 * Who uses it: CharactersPage, BiblePage and IdeasPage, which keep the filter's choice and narrow
 * their lists with lib/seriesFilter.ts, then show SeriesListNote under them. What it calls:
 * SegmentedControl.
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

/** The note's key for each list. */
const noteKeys: Record<SeriesListKind, string> = {
  characters: 'series.items.noteCharacters',
  entries: 'series.items.noteEntries',
  ideas: 'series.items.noteIdeas',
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
 * @returns the two side by side, the line wrapping under the filter when there is no room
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
    <div className="flex min-w-0 flex-wrap items-center gap-x-4 gap-y-3">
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
      <p className="m-0 min-w-0 type-meta">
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

/**
 * The line under a book's list in a series: what a series item means for the book and its readers
 * (board E42's note under the characters).
 *
 * @param props.kind - which list it closes
 * @param props.seriesName - the series' name, as readers see it beside the series' items
 * @returns the line
 */
export function SeriesListNote({ kind, seriesName }: { kind: SeriesListKind; seriesName: string }) {
  const { t } = useAtlasTranslation();
  return <p className="m-0 type-meta text-ink-muted">{t(noteKeys[kind], { name: seriesName })}</p>;
}
