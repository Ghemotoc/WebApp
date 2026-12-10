/**
 * SeriesItemLabel: "From the series" or "This book only" beside a character, Story world entry,
 * relationship or idea in a book's Atlas (story PREMIUM-2b, board E42: "each labelled From the
 * series or This book only, in words, never by colour alone").
 *
 * Plain words in the small meta type, bold in the heading colour, as board E42 draws them at the
 * row's right (NEWLOOK-8b; a tinted pill with the books icon before). The words carry the meaning,
 * so it reads the same without colour; a screen-reader-only prefix says what the words are about.
 * Nothing shows for a book in no series.
 * Who uses it: CastList, RelationshipList, BibleContents and IdeaItem. What it calls: nothing.
 */
import { useAtlasTranslation } from '../registerAtlasTranslations';

/**
 * Renders the label.
 *
 * @param props.fromSeries - true for a series item, false for the book's own
 * @returns the words
 */
export function SeriesItemLabel({ fromSeries }: { fromSeries: boolean }) {
  const { t } = useAtlasTranslation();
  return (
    <span
      data-series-label={fromSeries ? 'series' : 'book'}
      className="shrink-0 type-meta font-semibold whitespace-nowrap text-ink-heading"
    >
      <span className="sr-only">{t('series.items.labelPrefix')} </span>
      {fromSeries ? t('series.items.fromSeries') : t('series.items.bookOnly')}
    </span>
  );
}
