/**
 * SeriesShareLine: on a character's sheet or a Story world entry, for a book in a series (story
 * PREMIUM-2b, board E42: "the character page says “Shared with 2 books”").
 *
 * A series item shows "Shared with 2 books" in bold and "A change here shows in every book that
 * uses it." A book's own item shows "Move into the series" (a quiet button) and "Every book in
 * The Salt Mine books can then use it."; pressed, the item joins the series and the line turns
 * into the shared one. Once premium closes, a free writer sees the Premium note instead (E44).
 * Nothing shows for a book in no series.
 * Who uses it: CharacterSheet and BibleEntryEditor. What it calls: useSeriesItemChangers
 * (move_plan_item_to_series()).
 */
import { useState } from 'react';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { PremiumNote } from '@/features/premium/components/PremiumNote';

import { refusalHintOf } from '../api/checkedAnswer';
import type { BookSeries, SeriesItemKind } from '../api/seriesItems';
import { useSeriesItemChangers } from '../hooks/useSeriesItems';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/** What the line needs. */
export interface SeriesShareLineProps {
  storySlug: string;
  /** The book's series, or null for a book in none. */
  series: BookSeries | null;
  kind: SeriesItemKind;
  itemId: string;
  fromSeries: boolean;
  /** How many books use the item (series items only). */
  sharedWith: number;
}

/** "Move into the series" with its note, and what happened when it was pressed. */
function MoveIntoSeries({
  storySlug,
  series,
  kind,
  itemId,
}: Pick<SeriesShareLineProps, 'storySlug' | 'kind' | 'itemId'> & { series: BookSeries }) {
  const { t } = useAtlasTranslation();
  const { moveToSeries } = useSeriesItemChangers(storySlug);
  const [refusal, setRefusal] = useState<'none' | 'premium' | 'other'>('none');
  const [isMoving, setIsMoving] = useState(false);

  /** Moves the item; the list behind is read again and this line becomes the shared one. */
  async function move() {
    setRefusal('none');
    setIsMoving(true);
    try {
      await moveToSeries(kind, itemId);
    } catch (error: unknown) {
      setRefusal(refusalHintOf(error) === 'premium' ? 'premium' : 'other');
    } finally {
      setIsMoving(false);
    }
  }

  return (
    <div className="flex min-w-0 flex-col gap-2">
      <div className="flex flex-wrap items-center gap-3">
        <Button variant="secondary" disabled={isMoving} onClick={() => void move()}>
          {t('series.items.move.button')}
        </Button>
        <p className="m-0 type-meta">{t('series.items.move.note', { name: series.name })}</p>
      </div>
      <div aria-live="polite">
        {refusal === 'premium' && <PremiumNote sentence={t('series.premiumNote')} />}
        {refusal === 'other' && <Notice tone="error">{t('series.items.move.failed')}</Notice>}
      </div>
    </div>
  );
}

/**
 * Renders the line.
 *
 * @returns the shared line, Move into the series, or nothing for a book in no series
 */
export function SeriesShareLine(props: SeriesShareLineProps) {
  const { t } = useAtlasTranslation();
  const { series, fromSeries, sharedWith } = props;
  if (series === null) return null;
  if (!fromSeries) return <MoveIntoSeries {...props} series={series} />;
  return (
    <p className="m-0 type-meta">
      <strong className="font-semibold text-ink-heading">
        {t('series.items.shared', { count: sharedWith })}
      </strong>{' '}
      {t('series.items.sharedNote')}
    </p>
  );
}
