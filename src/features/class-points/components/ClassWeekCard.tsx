/**
 * ClassWeekCard: "This week" on the teacher's class page (bundle BOOKS-8, part 8b; board
 * G08-ClassTeacher, user story 8.8: "This week: totals for the whole class only, never one
 * pupil's; the class points table is one tap away").
 *
 * What it shows: the heading, "Totals for the class, never for one pupil here.", four label and
 * value rows (class points given of what the class could give, notes from classmates, chapters
 * shared since Monday, points reported and still being checked) and "Open class points". With
 * class points off it says so instead of the rows. NEWLOOK-10: a white box with the line (the
 * kit's .lbox), and an 8 px raspberry bar under the first row for the share of points given.
 * Who shows it: ClassSpaceContent, for the teacher only (the database sends the totals to nobody
 * else). What it calls: useClassPointsSummary → class_points_summary()'s 'week'.
 */
import { Link } from 'react-router';

import { LabelRows } from '@/components/ui/LabelRows';

import type { ClassWeekTotals } from '../api/classPointsSummary';
import { useClassPointsSummary } from '../hooks/useClassPoints';
import { useClassPointsTranslation } from '../registerClassPointsTranslations';

/**
 * The first row: points given of what the class could give, with the bar under it (board G08).
 *
 * @param props.week - this week's totals
 * @returns the row and its bar
 */
function GivenRow({ week }: { week: ClassWeekTotals }) {
  const { t } = useClassPointsTranslation();
  const value = t('week.givenValue', { given: week.given, possible: week.possible });
  // Step 1: the share given, capped at 100 so the bar never runs past its track.
  const percent =
    week.possible > 0 ? Math.min(100, Math.round((week.given / week.possible) * 100)) : 0;
  return (
    <div className="flex flex-col gap-2 border-b border-hairline pb-2">
      <div className="flex items-baseline justify-between gap-4 type-body">
        <span className="text-ink-muted">{t('week.given')}</span>
        <span className="font-semibold text-ink-heading">{value}</span>
      </div>
      <span
        role="img"
        aria-label={t('week.givenBar', { given: week.given, possible: week.possible })}
        className="block h-2 overflow-hidden rounded-cover bg-hairline"
      >
        <span
          className="block h-full rounded-cover bg-primary"
          style={{ width: `${String(percent)}%` }}
        />
      </span>
    </div>
  );
}

/**
 * The four rows.
 *
 * @param props.week - this week's totals
 * @returns the label and value list
 */
function WeekRows({ week }: { week: ClassWeekTotals }) {
  const { t } = useClassPointsTranslation();
  const reported =
    week.reported === 0
      ? t('week.reportedNone')
      : t('week.reportedValue', { count: week.reported });
  return (
    <div className="flex flex-col gap-2">
      <GivenRow week={week} />
      <LabelRows
        look="spread"
        rows={[
          { label: t('week.notes'), value: week.notes },
          {
            label: t('week.chapters'),
            value: t('week.chaptersValue', { count: week.chaptersShared }),
          },
          { label: t('week.reported'), value: reported },
        ]}
      />
    </div>
  );
}

/**
 * Renders the section.
 *
 * @param props.slug - the class's address
 * @returns the section, or nothing for anyone but the teacher
 */
export function ClassWeekCard({ slug }: { slug: string }) {
  const { t } = useClassPointsTranslation();
  const summary = useClassPointsSummary(slug).data;
  if (summary === undefined || summary === null || summary.role !== 'teacher') return null;
  const week = summary.classWeek;
  return (
    <section
      aria-labelledby="class-week-heading"
      className="flex flex-col gap-3 rounded-card border border-border bg-paper p-6"
    >
      <h2 id="class-week-heading" className="m-0 type-subheading">
        {t('week.title')}
      </h2>
      <p className="m-0 type-meta text-ink-muted">{t('week.intro')}</p>
      {summary.isEnabled && week !== null ? (
        <WeekRows week={week} />
      ) : (
        <p className="m-0 type-body text-ink-muted">{t('week.off')}</p>
      )}
      <Link
        to={`/spaces/${slug}/points`}
        className="mt-1 w-fit type-label font-semibold text-link underline underline-offset-3"
      >
        {t('card.openTable')}
      </Link>
    </section>
  );
}
