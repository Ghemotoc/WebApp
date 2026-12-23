/**
 * NumbersTable: a table of numbers over time on the staff Metrics page, one row a day, week or
 * month (GROWTH-STATS-1; shared since S1-E15-07).
 *
 * With "Table" chosen it takes the graphs' place; with "Chart" chosen it is visually hidden and
 * gives screen readers the numbers the drawings hold.
 * Who uses it: GrowthTable and PostingTable. It calls nothing.
 */

/** What the table shows. */
export interface NumbersTableProps {
  caption: string;
  /** The first column's name, for example "Week of", then the others. */
  periodLabel: string;
  columnLabels: string[];
  /** Newest first; each row has a cell for every column. */
  rows: { period: string; cells: string[] }[];
  /** Whether the reader chose "Table". */
  isVisible: boolean;
}

const headerCell = 'sticky top-0 bg-surface px-3 py-3 type-meta font-semibold';
const bodyCell = 'border-t border-hairline px-3 py-3';

/**
 * Renders the table.
 *
 * @returns the table in its scrolling, focusable box
 */
export function NumbersTable({
  caption,
  periodLabel,
  columnLabels,
  rows,
  isVisible,
}: NumbersTableProps) {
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
              {periodLabel}
            </th>
            {columnLabels.map((label) => (
              <th key={label} scope="col" className={`${headerCell} text-right`}>
                {label}
              </th>
            ))}
          </tr>
        </thead>
        <tbody>
          {rows.map((row) => (
            <tr key={row.period}>
              <th scope="row" className={`${bodyCell} text-left font-semibold whitespace-nowrap`}>
                {row.period}
              </th>
              {row.cells.map((cell, index) => (
                <td
                  key={columnLabels[index]}
                  className={`${bodyCell} text-right whitespace-nowrap`}
                >
                  {cell}
                </td>
              ))}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
