/**
 * GrowthTable: the growth graphs' numbers as one table (bundle GROWTH-STATS-1), newest first.
 *
 * Who uses it: GrowthSection. What it calls: NumbersTable, which also hides it beside the graphs.
 */
import { useTranslation } from 'react-i18next';

import { pointDate } from '@/features/writing/lib/followersLabels';
import { dateLocaleFor } from '@/lib/romania-time';

import type { GrowthNumbers, GrowthPoint } from '../../api/growthNumbers';

import { NumbersTable } from './NumbersTable';

/** The columns after the date, in order. */
const columns = [
  'members',
  'newMembers',
  'works',
  'newWorks',
  'classics',
  'newClassics',
  'reads',
  'active',
  'writers',
] as const satisfies readonly (keyof GrowthPoint)[];

/**
 * Renders the table.
 *
 * @param props.numbers - the graphs' numbers
 * @param props.isVisible - whether the reader chose "Table"
 * @returns the table
 */
export function GrowthTable({
  numbers,
  isVisible,
}: {
  numbers: GrowthNumbers;
  isVisible: boolean;
}) {
  const { t, i18n } = useTranslation('staff');
  const locale = dateLocaleFor(i18n.language);
  const rows = [...numbers.points].reverse().map((point) => ({
    period: pointDate(point.startsOn, numbers.step, i18n.language),
    cells: columns.map((column) => point[column]?.toLocaleString(locale) ?? '–'),
  }));
  return (
    <NumbersTable
      caption={t('metrics.growth.tableCaption')}
      periodLabel={t(`metrics.growth.periods.${numbers.step}`)}
      columnLabels={columns.map((column) => t(`metrics.growth.columns.${column}`))}
      rows={rows}
      isVisible={isVisible}
    />
  );
}
