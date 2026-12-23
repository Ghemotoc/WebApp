/**
 * PostingTable: the posting numbers week by week as one table (story S1-E15-07), newest first. A
 * share shows both its numbers beside it.
 *
 * Who uses it: PostingSection. What it calls: NumbersTable, which also hides it beside the graphs.
 */
import { useTranslation } from 'react-i18next';

import { pointDate } from '@/features/writing/lib/followersLabels';
import { dateLocaleFor } from '@/lib/romania-time';

import type { PostingWeek } from '../../api/postingNumbers';
import {
  type PostingReading,
  postingMeasures,
  postingValue,
  readingOf,
} from '../../lib/postingNumbers';

import { NumbersTable } from './NumbersTable';

/**
 * Renders the table.
 *
 * @param props.weeks - oldest first
 * @param props.isVisible - whether the reader chose "Table"
 * @returns the table
 */
export function PostingTable({ weeks, isVisible }: { weeks: PostingWeek[]; isVisible: boolean }) {
  const { t, i18n } = useTranslation('staff');
  const locale = dateLocaleFor(i18n.language);
  /** "4" for a count, "25% (6 of 24)" for a share, a dash when there is no number yet. */
  const cellOf = (reading: PostingReading) => {
    const value = postingValue(reading);
    if (value === null) return '–';
    if (reading.outOf === null) return value.toLocaleString(locale);
    return `${value}% (${t('metrics.posting.outOf', {
      part: reading.count.toLocaleString(locale),
      whole: reading.outOf.toLocaleString(locale),
    })})`;
  };
  const rows = [...weeks].reverse().map((week) => ({
    period: pointDate(week.startsOn, 'week', i18n.language),
    cells: postingMeasures.map((measure) => cellOf(readingOf(week, measure))),
  }));
  return (
    <NumbersTable
      caption={t('metrics.posting.tableCaption')}
      periodLabel={t('metrics.growth.periods.week')}
      columnLabels={postingMeasures.map((measure) => t(`metrics.posting.measures.${measure}`))}
      rows={rows}
      isVisible={isVisible}
    />
  );
}
