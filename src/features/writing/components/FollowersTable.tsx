/**
 * FollowersTable: the followers line's numbers as a table (bundle CALM-7b; design handover Step 4).
 *
 * With "Chart" chosen it is visually hidden and carries the drawing's numbers for screen readers;
 * with "Table" chosen (board D01's Chart / Table switch, NEWLOOK-7a) it shows in the framed table
 * box in place of the line. A caption with the time range ("Followers at the end of each week,
 * last 90 days"), then one row a point with its date, the followers at its end and the new follows
 * in it, each "fewer than 5" where the rule says so (S1-E3-07, criterion 2).
 * Who uses it: FollowersChart. It calls nothing.
 */

import type { FollowersPoint, FollowersRange, FollowersStep } from '../api/followersLine';
import { formatShownCount } from '../lib/dashboardNumbers';
import { pointDate } from '../lib/followersLabels';
import { useYourWritingTranslation } from '../registerYourWritingTranslations';

/** What the table needs. */
export interface FollowersTableProps {
  points: FollowersPoint[];
  step: FollowersStep;
  range: FollowersRange;
  /** True when the writer chose "Table": the table shows instead of hiding. */
  isVisible?: boolean;
}

/** The visible table's cells, as in the chapter numbers table (kit .tbox). */
const headerCell = 'bg-surface px-4 py-3 text-left type-meta font-semibold';
const bodyCell = 'border-t border-hairline px-4 py-3 text-left';

/**
 * Renders the hidden table.
 *
 * @param props.points - the line's points, oldest first
 * @param props.step - what one point stands for
 * @param props.range - the chosen time range
 * @returns the table
 */
export function FollowersTable({ points, step, range, isVisible = false }: FollowersTableProps) {
  const { t, i18n } = useYourWritingTranslation();
  const fewer = t('yourWriting:dashboard.fewerThanFive');
  // The wrapper is what hides the table: overflow:hidden doesn't clip a table box, so
  // sr-only on the <table> itself let it widen a phone screen (e2e/narrow-screens.spec.ts).
  return (
    <div
      className={
        isVisible ? 'max-h-80 overflow-auto rounded-field border border-border' : 'sr-only'
      }
    >
      <table className={isVisible ? 'w-full border-collapse type-body tabular-nums' : undefined}>
        <caption className={isVisible ? 'sr-only' : undefined}>
          {t(`yourWriting:dashboard.followers.tableCaption.${step}`, {
            range: t(`yourWriting:dashboard.followers.rangesInSentence.${range}`),
          })}
        </caption>
        <thead>
          <tr>
            <th scope="col" className={isVisible ? headerCell : undefined}>
              {t(`yourWriting:dashboard.followers.whenColumn.${step}`)}
            </th>
            <th scope="col" className={isVisible ? headerCell : undefined}>
              {t('yourWriting:dashboard.followers.totalColumn')}
            </th>
            <th scope="col" className={isVisible ? headerCell : undefined}>
              {t(`yourWriting:dashboard.followers.gainedColumn.${step}`)}
            </th>
          </tr>
        </thead>
        <tbody>
          {points.map((point) => (
            <tr key={point.startsOn}>
              <th scope="row" className={isVisible ? `${bodyCell} font-semibold` : undefined}>
                {pointDate(point.startsOn, step, i18n.language)}
              </th>
              <td className={isVisible ? bodyCell : undefined}>
                {formatShownCount(point.total, i18n.language, fewer)}
              </td>
              <td className={isVisible ? bodyCell : undefined}>
                {formatShownCount(point.gained, i18n.language, fewer)}
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
