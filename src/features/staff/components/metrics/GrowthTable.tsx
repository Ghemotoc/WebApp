/**
 * GrowthTable: the growth graphs' numbers as one table (bundle GROWTH-STATS-1), newest first.
 *
 * With "Table" chosen it takes the graphs' place; with "Chart" chosen it is visually hidden and
 * gives screen readers the numbers the drawings hold.
 * Who uses it: GrowthSection. It calls nothing.
 */
import { useTranslation } from 'react-i18next';

import { pointDate } from '@/features/writing/lib/followersLabels';
import { dateLocaleFor } from '@/lib/romania-time';

import type { GrowthNumbers, GrowthPoint } from '../../api/growthNumbers';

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

const headerCell = 'sticky top-0 bg-surface px-3 py-3 type-meta font-semibold';
const bodyCell = 'border-t border-hairline px-3 py-3';

/**
 * Renders the table.
 *
 * @param props.numbers - the graphs' numbers
 * @param props.isVisible - whether the reader chose "Table"
 * @returns the table in its scrolling, focusable box
 */
export function GrowthTable({
  numbers,
  isVisible,
}: {
  numbers: GrowthNumbers;
  isVisible: boolean;
}) {
  const { t, i18n } = useTranslation('staff');
  const caption = t('metrics.growth.tableCaption');
  const newestFirst = [...numbers.points].reverse();
  // The wrapper hides the table, not the table itself: sr-only on a <table> widens narrow screens.
  return (
    <div
      {...(isVisible ? { role: 'region', 'aria-label': caption, tabIndex: 0 } : {})}
      className={
        isVisible
          ? 'max-h-[640px] overflow-auto rounded-card border border-border bg-surface'
          : 'sr-only'
      }
    >
      <table className="w-full border-collapse type-body tabular-nums">
        <caption className="sr-only">{caption}</caption>
        <thead>
          <tr>
            <th scope="col" className={`${headerCell} text-left`}>
              {t(`metrics.growth.periods.${numbers.step}`)}
            </th>
            {columns.map((column) => (
              <th key={column} scope="col" className={`${headerCell} text-right`}>
                {t(`metrics.growth.columns.${column}`)}
              </th>
            ))}
          </tr>
        </thead>
        <tbody>
          {newestFirst.map((point) => (
            <tr key={point.startsOn}>
              <th scope="row" className={`${bodyCell} text-left font-semibold whitespace-nowrap`}>
                {pointDate(point.startsOn, numbers.step, i18n.language)}
              </th>
              {columns.map((column) => (
                <td key={column} className={`${bodyCell} text-right`}>
                  {point[column]?.toLocaleString(dateLocaleFor(i18n.language)) ?? '–'}
                </td>
              ))}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
