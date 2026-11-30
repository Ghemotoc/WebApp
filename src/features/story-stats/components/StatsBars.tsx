/**
 * StatsBars: a list of named totals as bars or as a table, for Countries, Language editions and
 * Where reads come from (story PREMIUM-4; board D22).
 *
 * The chart is real text: each row's name and number are written out, and only the bar is
 * drawing, so a screen reader reads the same numbers. A total under 5 has no bar and says "fewer
 * than 5". The table view is a plain table of the same rows.
 * Who uses it: StatsPlaces and StatsSources. What it calls: formatShownCount.
 */
import { formatShownCount } from '@/features/writing/lib/dashboardNumbers';

import type { StatsView } from '../hooks/useStatsView';
import { useStoryStatsTranslation } from '../registerStoryStatsTranslations';
import { languageAttributes } from '@/lib/text-direction';

/** One row: its name and its total (null for fewer than 5). */
export interface StatsBarRow {
  key: string;
  label: string;
  /** The row name's own language, when it differs from the page's ("Română"). */
  lang?: string;
  reads: number | null;
}

/** What the list needs. */
interface StatsBarsProps {
  rows: StatsBarRow[];
  view: StatsView;
  /** The table's first column heading ("Country"). */
  itemHeading: string;
}

/** The rows as a table. */
function BarsTable({ rows, itemHeading }: Omit<StatsBarsProps, 'view'>) {
  const { t, i18n } = useStoryStatsTranslation();
  return (
    <table className="w-full border-collapse type-body">
      <thead>
        <tr className="border-b border-hairline text-left type-meta">
          <th className="py-2 font-semibold">{itemHeading}</th>
          <th className="py-2 text-right font-semibold">{t('reads')}</th>
        </tr>
      </thead>
      <tbody>
        {rows.map((row) => (
          <tr key={row.key} className="border-b border-hairline">
            <th
              scope="row"
              {...languageAttributes(row.lang)}
              className="py-2 text-left font-semibold text-ink-heading"
            >
              {row.label}
            </th>
            <td className="py-2 text-right">
              {formatShownCount(row.reads, i18n.language, t('fewerThanFive'))}
            </td>
          </tr>
        ))}
      </tbody>
    </table>
  );
}

/**
 * Renders the rows as bars or as a table.
 *
 * @returns the list, or a quiet line when the period has no reads
 */
export function StatsBars({ rows, view, itemHeading }: StatsBarsProps) {
  const { t, i18n } = useStoryStatsTranslation();
  if (rows.every((row) => row.reads === 0)) {
    return <p className="m-0 type-body text-ink-muted">{t('listEmpty')}</p>;
  }
  if (view === 'table') return <BarsTable rows={rows} itemHeading={itemHeading} />;
  // The longest bar is the largest total; the others are drawn to scale against it.
  const largest = Math.max(1, ...rows.map((row) => row.reads ?? 0));
  return (
    <ul className="m-0 flex list-none flex-col gap-2 p-0">
      {rows.map((row) => (
        <li key={row.key} className="grid grid-cols-[minmax(0,8rem)_1fr_auto] items-center gap-3">
          <span
            {...languageAttributes(row.lang)}
            className="type-label font-semibold text-ink-heading"
          >
            {row.label}
          </span>
          <span aria-hidden="true" className="h-2">
            {row.reads !== null && row.reads > 0 && (
              <span
                className="block h-2 rounded-full bg-(--thread)"
                style={{ width: `${Math.max(2, (row.reads / largest) * 100)}%` }}
              />
            )}
          </span>
          <span className="type-body text-right">
            {formatShownCount(row.reads, i18n.language, t('fewerThanFive'))}
          </span>
        </li>
      ))}
    </ul>
  );
}
