/**
 * RatingTick: "“Everyone” is the right rating for this chapter", which the writer ticks before a
 * chapter is shared (story S1-E3-24; Nora, SAFETY, 28 Dec 2026).
 *
 * Every new story starts as "Everyone" until its writer changes it, so nobody else can tell a chosen
 * rating from a forgotten one, and first readers may be under 18.
 * Who shows it: StartSharing and SharedChapter. What it calls: nothing; "Change the rating" leads to
 * Story settings.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { FieldProblem } from '@/components/ui/FieldProblem';
import { unitContext, type ChapterUnit } from '@/lib/chapter-kinds';

import type { FirstReadersPageData } from '../api/firstReaders';
import { ratingTickId, type RatingTickState } from '../hooks/useRatingTick';
import { useFirstReadersTranslation } from '../registerFirstReadersTranslations';

/**
 * Renders the box, its words and the way to another rating.
 *
 * @returns the row
 */
export function RatingTick(props: {
  tick: RatingTickState;
  page: FirstReadersPageData;
  unit: ChapterUnit;
}) {
  const { t } = useFirstReadersTranslation();
  const { tick, page } = props;
  const problemId = `${ratingTickId}-problem`;
  const rating = t(`rating.${page.rating}`, { ns: 'writing' });
  return (
    <div className="flex flex-col items-start gap-2">
      <div className="flex items-start gap-3">
        <input
          id={ratingTickId}
          type="checkbox"
          checked={tick.isTicked}
          aria-describedby={tick.isMissing ? problemId : undefined}
          aria-invalid={tick.isMissing ? true : undefined}
          onChange={(event) => tick.setTicked(event.target.checked)}
          className="size-6 shrink-0 cursor-pointer accent-(--link)"
        />
        <label htmlFor={ratingTickId} className="cursor-pointer type-body text-ink">
          {t('rating.fits', { rating, ...unitContext(props.unit) })}
        </label>
      </div>
      <FieldProblem id={problemId} isShown={tick.isMissing}>
        {t('rating.missing')}
      </FieldProblem>
      <Link
        to={`/write/s/${page.story.slug}/settings`}
        className={buttonClassName({ variant: 'text' })}
      >
        {t('rating.change')}
      </Link>
    </div>
  );
}
