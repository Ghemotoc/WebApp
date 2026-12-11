/**
 * ClassPointsCard: class points on a class space's page (bundle CLASS-POINTS, part 1; stories
 * S1-E8-13 and S1-E8-14).
 *
 * What it shows, only while the teacher has class points on:
 * - to a pupil (board G03, BOOKS-8; NEWLOOK-10): "10 points to give this week", how to give
 *   them, "7 of 10 left · new points on Monday" with the figure big, ten squares (one a point), the chapters they gave points to this week with Move,
 *   and that points can be moved until Sunday at 23:59. The points their own chapters received
 *   show on those chapters (board G06). Never a total of anyone else's, and no list of pupils in
 *   any order (Robert, 13 Nov 2026, decisions 2 and 5).
 * - to the teacher: that points are on, and the link to the table at /spaces/<slug>/points.
 * Anyone else sees nothing. No ad or banner sits beside it (class spaces never have ads).
 * Who shows it: ClassSpaceContent, for a class space the viewer may read.
 * What it calls: useClassPointsSummary → class_points_summary().
 */
import { Trans } from 'react-i18next';
import { Link } from 'react-router';

import { MetaLine } from '@/components/ui/MetaLine';
import { Notice } from '@/components/ui/Notice';

import type { ClassPointsSummary, GivenPoints } from '../api/classPointsSummary';
import { useClassPointsSummary } from '../hooks/useClassPoints';
import { weekdayText } from '../lib/classPointsDates';
import { useClassPointsTranslation } from '../registerClassPointsTranslations';

/**
 * Board G03's box (NEWLOOK-10): the one box surface with its edge, 24 px inside, in the side
 * column; the competition stays the page's one coloured panel.
 */
const cardClasses = 'flex flex-col gap-3 rounded-card border border-border bg-surface p-6';

/**
 * The ten squares (board G03): one a point, the points still to give filled in Revolver, the
 * given ones a dashed outline. The row is one meter for screen readers ("3 of 10 points given
 * this week"); the squares themselves are pictures.
 *
 * @param props.budget - the week's points
 * @param props.left - the points still to give
 * @returns the meter
 */
function PointSquares({ budget, left }: { budget: number; left: number }) {
  const { t } = useClassPointsTranslation();
  const given = budget - left;
  const squares = Array.from({ length: budget }, (_, index) => index < left);
  return (
    <div
      role="meter"
      aria-label={t('card.meterLabel')}
      aria-valuemin={0}
      aria-valuemax={budget}
      aria-valuenow={given}
      aria-valuetext={t('card.meterText', { count: budget, given })}
      className="flex flex-wrap gap-1"
    >
      {squares.map((isLeft, index) => (
        <span
          key={index}
          aria-hidden="true"
          className={
            isLeft
              ? 'size-6 rounded-cover bg-chip-on'
              : 'size-6 rounded-cover border border-dashed border-control-border'
          }
        />
      ))}
    </div>
  );
}

/**
 * "7 of 10 left · new points on Monday", the figure big (board G03).
 *
 * @returns the line
 */
function LeftLine({ budget, left, day }: { budget: number; left: number; day: string }) {
  const { t } = useClassPointsTranslation();
  return (
    <p className="m-0 flex flex-wrap items-baseline gap-x-2 type-meta text-ink-muted">
      <span>
        <Trans
          t={t}
          i18nKey="card.leftBig"
          count={budget}
          values={{ left, count: budget }}
          components={{ big: <span className="type-title text-ink-heading" /> }}
        />
      </span>
      <span>{`· ${t('card.resetsShort', { day })}`}</span>
    </p>
  );
}

/**
 * One chapter the pupil gave points to this week, with Move (board G03).
 *
 * @param props.gift - the chapter and the points
 * @returns the list item
 */
function GivenRow({ gift }: { gift: GivenPoints }) {
  const { t } = useClassPointsTranslation();
  const address = `/s/${gift.storySlug}/${gift.chapterCode}`;
  return (
    <li className="flex items-center gap-3 border-t border-hairline py-3">
      <span className="flex min-w-0 flex-1 flex-col gap-1">
        <Link
          to={address}
          className="type-body font-semibold break-words text-ink-heading no-underline hover:underline"
        >
          {gift.storyTitle}
        </Link>
        <MetaLine
          facts={[
            { text: gift.writerName },
            { text: t('card.chapter', { number: gift.chapterPosition }) },
          ]}
        />
      </span>
      <span className="flex-none type-meta font-semibold text-ink-heading">
        {t('card.points', { count: gift.points })}
      </span>
      {/* Moving points happens at the end of the chapter, where they were given. */}
      <Link
        to={`${address}#chapter-class-points-heading`}
        aria-label={t('card.moveLabel', { title: gift.storyTitle })}
        className="flex min-h-11 flex-none items-center type-label font-semibold text-link underline"
      >
        {t('card.move')}
      </Link>
    </li>
  );
}

/**
 * A pupil's week (board G03): the budget, how to give, a meter of what is left, the day new points
 * come and what was given this week. Never a total of anyone else's, and no list of pupils in any
 * order (Robert, 13 Nov 2026, decisions 2 and 5).
 *
 * @returns the card's lines
 */
function PupilLines({ summary }: { summary: ClassPointsSummary }) {
  const { t, i18n } = useClassPointsTranslation();
  if (summary.week === null) return null;
  const { budget } = summary;
  const { left, resetsOn } = summary.week;
  return (
    <>
      <h2 id="class-points-heading" className="m-0 type-subheading text-ink-heading">
        {t('card.pupilTitle', { count: budget })}
      </h2>
      <p className="m-0 type-body text-ink-muted">{t('card.intro', { cap: summary.cap })}</p>
      <LeftLine budget={budget} left={left} day={weekdayText(resetsOn, i18n.language)} />
      <PointSquares budget={budget} left={left} />
      {summary.given.length > 0 && (
        <div className="flex flex-col pt-3">
          <h3 className="eyebrow m-0 pb-3">{t('card.givenTitle')}</h3>
          <ul className="m-0 flex list-none flex-col p-0">
            {summary.given.map((gift) => (
              <GivenRow key={`${gift.storySlug}/${gift.chapterCode}`} gift={gift} />
            ))}
          </ul>
        </div>
      )}
      <p className="m-0 type-meta text-ink-muted">{t('card.moveNote')}</p>
    </>
  );
}

/**
 * The teacher's lines: points are on, and the way to the table.
 *
 * @returns the card's lines
 */
function TeacherLines({ slug }: { slug: string }) {
  const { t } = useClassPointsTranslation();
  return (
    <>
      <h2
        id="class-points-heading"
        className="m-0 font-heading type-heading font-bold text-ink-heading"
      >
        {t('card.teacherTitle')}
      </h2>
      <p className="m-0 type-body text-ink-muted">{t('card.teacherBody')}</p>
      <Link to={`/spaces/${slug}/points`} className="w-fit font-semibold text-link underline">
        {t('card.openTable')}
      </Link>
    </>
  );
}

/**
 * Renders the card, or nothing while points are off or for someone outside the class.
 *
 * @param props.slug - the class's address
 * @returns the card
 */
export function ClassPointsCard({ slug }: { slug: string }) {
  const { t } = useClassPointsTranslation();
  const read = useClassPointsSummary(slug);
  if (read.isError) return <Notice tone="error">{t('card.loadFailed')}</Notice>;
  const summary = read.data;
  if (summary === undefined || summary === null || !summary.isEnabled) return null;
  return (
    <section aria-labelledby="class-points-heading" className={cardClasses}>
      {summary.role === 'teacher' ? <TeacherLines slug={slug} /> : <PupilLines summary={summary} />}
    </section>
  );
}
