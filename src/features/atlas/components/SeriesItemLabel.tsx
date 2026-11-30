/**
 * SeriesItemLabel: "From the series" or "This book only" beside a character, Story world entry,
 * relationship or idea in a book's Atlas (story PREMIUM-2b, board E42: "each labelled From the
 * series or This book only, in words, never by colour alone").
 *
 * A 24 px information pill: the series one on the soft tint with the books icon, the book's own
 * one with a plain edge. The words carry the meaning, so it reads the same without colour; a
 * screen-reader-only prefix says what the words are about. Nothing shows for a book in no series.
 * Who uses it: CastList, RelationshipList, BibleContents and IdeaItem. What it calls: ActionIcon.
 */
import { ActionIcon } from '@/components/icons/ActionIcon';
import { cn } from '@/lib/utils';

import { useAtlasTranslation } from '../registerAtlasTranslations';

/**
 * Renders the label.
 *
 * @param props.fromSeries - true for a series item, false for the book's own
 * @returns the pill
 */
export function SeriesItemLabel({ fromSeries }: { fromSeries: boolean }) {
  const { t } = useAtlasTranslation();
  return (
    <span
      data-series-label={fromSeries ? 'series' : 'book'}
      className={cn(
        'inline-flex h-6 shrink-0 items-center justify-center gap-1 rounded-full px-2 type-meta leading-none font-semibold whitespace-nowrap',
        fromSeries ? 'bg-tint text-ink-heading' : 'border border-border text-ink',
      )}
    >
      {fromSeries && <ActionIcon name="books" size={14} />}
      <span className="sr-only">{t('series.items.labelPrefix')} </span>
      {fromSeries ? t('series.items.fromSeries') : t('series.items.bookOnly')}
    </span>
  );
}
