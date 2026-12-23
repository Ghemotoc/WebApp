/**
 * PostingChart: one posting number in its box on the staff Metrics page (story S1-E15-07): its
 * name, the latest number, what it counts, then the weeks as a line.
 *
 * Who uses it: PostingSection, once for each of the five numbers. What it calls: GrowthPlot and
 * lib/postingNumbers.
 */
import { useId } from 'react';
import { useTranslation } from 'react-i18next';

import { dateLocaleFor } from '@/lib/romania-time';

import type { PostingWeek } from '../../api/postingNumbers';
import { isShare, type PostingMeasure, postingValue, readingOf } from '../../lib/postingNumbers';

import { GrowthPlot } from './GrowthPlot';

/**
 * Renders the box.
 *
 * @param props.measure - which of the five numbers
 * @param props.weeks - oldest first, at least one
 * @returns the section
 */
export function PostingChart({
  measure,
  weeks,
}: {
  measure: PostingMeasure;
  weeks: PostingWeek[];
}) {
  const { t, i18n } = useTranslation('staff');
  const headingId = useId();
  const locale = dateLocaleFor(i18n.language);
  const values = weeks.map((week) => postingValue(readingOf(week, measure)));
  const latest = values.at(-1) ?? null;
  const newestWeek = weeks.at(-1);
  const reading = newestWeek === undefined ? null : readingOf(newestWeek, measure);
  const unit = isShare(measure) ? '%' : '';
  const heading = t(`metrics.posting.measures.${measure}`);
  return (
    <section
      aria-labelledby={headingId}
      className="flex min-w-0 flex-col gap-4 rounded-card border border-border bg-surface p-6"
    >
      <div className="flex flex-col gap-1">
        <h3 id={headingId} className="m-0 type-label font-semibold text-ink-heading">
          {heading}
        </h3>
        <p className="m-0 flex flex-wrap items-baseline gap-x-3 type-title text-ink-heading tabular-nums">
          {latest === null ? '–' : `${latest.toLocaleString(locale)}${unit}`}
          {latest !== null && reading !== null && reading.outOf !== null && (
            <span className="type-body text-ink-muted">
              {t('metrics.posting.outOf', {
                part: reading.count.toLocaleString(locale),
                whole: reading.outOf.toLocaleString(locale),
              })}
            </span>
          )}
        </p>
        {latest === null && (
          <p className="m-0 type-meta font-semibold text-ink-muted">
            {t('metrics.posting.noNumberYet')}
          </p>
        )}
        <p className="m-0 type-meta text-ink-muted">{t(`metrics.posting.details.${measure}`)}</p>
      </div>
      {values.some((value) => value !== null) && (
        <GrowthPlot
          name={t('metrics.growth.plotName', { measure: heading })}
          points={weeks}
          values={values}
          step="week"
          mark="line"
          unit={unit}
        />
      )}
    </section>
  );
}
