/**
 * GrowthChart: one growth graph in its box on the staff Metrics page (bundle GROWTH-STATS-1): what
 * it counts, the number today, a line saying what that number is, then the drawing.
 *
 * Who uses it: GrowthSection, once for each of the six measures. What it calls: GrowthPlot and
 * lib/growthCharts.
 */
import { useId } from 'react';
import { useTranslation } from 'react-i18next';

import { pointDate } from '@/features/writing/lib/followersLabels';
import { dateLocaleFor } from '@/lib/romania-time';

import type { GrowthNumbers } from '../../api/growthNumbers';
import {
  type GrowthMeasure,
  type GrowthMode,
  headlineOf,
  markFor,
  valueOf,
} from '../../lib/growthCharts';

import { GrowthPlot } from './GrowthPlot';

/** What the box needs. */
interface GrowthChartProps {
  measure: GrowthMeasure;
  mode: GrowthMode;
  numbers: GrowthNumbers;
}

/**
 * The line under the number: "+12 since 14 Oct", or what the number counts.
 *
 * @returns the words
 */
function useHeadlineDetail({ measure, numbers }: Omit<GrowthChartProps, 'mode'>): string {
  const { t, i18n } = useTranslation('staff');
  const { gained } = headlineOf(numbers.points, measure);
  // The day the first point starts; a month's point is named by its month.
  const date = pointDate(numbers.points[0]?.startsOn ?? '', numbers.step, i18n.language);
  if (gained !== null) {
    return t('metrics.growth.gained', {
      value: gained.toLocaleString(dateLocaleFor(i18n.language)),
      date,
    });
  }
  if (measure === 'reads') return t('metrics.growth.readsDetail', { date });
  return t(`metrics.growth.${measure}Detail.${numbers.step}`);
}

/**
 * Renders the box.
 *
 * @returns the section
 */
export function GrowthChart({ measure, mode, numbers }: GrowthChartProps) {
  const { t, i18n } = useTranslation('staff');
  const headingId = useId();
  const { value } = headlineOf(numbers.points, measure);
  const detail = useHeadlineDetail({ measure, numbers });
  const values = numbers.points.map((point) => valueOf(point, measure, mode));
  const heading = t(`metrics.growth.measures.${measure}`);
  return (
    <section
      aria-labelledby={headingId}
      className="flex min-w-0 flex-col gap-4 rounded-card border border-border bg-surface p-6"
    >
      <div className="flex flex-col gap-1">
        <h3 id={headingId} className="m-0 type-label font-semibold text-ink-heading">
          {heading}
        </h3>
        <p className="m-0 type-title text-ink-heading tabular-nums">
          {value === null ? '–' : value.toLocaleString(dateLocaleFor(i18n.language))}
        </p>
        <p className="m-0 type-meta text-ink-muted">
          {value === null ? t('metrics.notYet') : detail}
        </p>
      </div>
      {value !== null && (
        <GrowthPlot
          name={t('metrics.growth.plotName', { measure: heading })}
          points={numbers.points}
          values={values}
          step={numbers.step}
          mark={markFor(measure, mode)}
        />
      )}
    </section>
  );
}
