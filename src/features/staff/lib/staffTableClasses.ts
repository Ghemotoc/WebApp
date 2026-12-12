/**
 * staffTableClasses: the classes of a staff list table in the new look (boards S01, S02 and S05,
 * NEWLOOK-14), so every staff table draws the same box, header row and cells.
 *
 * Who calls it: staff list tables (the Members list, the story list, the audit log and others).
 * What it calls: nothing.
 *
 * The look: one box with the #E4DCD3 line and 16 px corners on the page colour; the column names
 * in semibold meta text on the Isabelline fill; 12 px by 16 px cells with a fine line between
 * rows (DoD: lists of labels and values have a 1 px line between rows).
 */

/**
 * The box round the table. Add `hidden lg:block` or the like where a page swaps in cards.
 * It scrolls sideways when a wide table meets a narrow box (the story list's ten columns at
 * 1440 px, Mac run BE), so no column is cut off out of reach; the links and buttons inside let
 * the keyboard scroll it, and the corners still clip the rows.
 */
export const staffTableBox = 'overflow-x-auto rounded-card border border-border bg-paper';

/** The table itself. */
export const staffTable = 'w-full border-collapse type-body text-ink';

/** The header row's group: the Isabelline fill with the line under it. */
export const staffTableHead = 'border-b border-border bg-surface';

/** A column name. */
export const staffTableHeading =
  'px-4 py-3 text-left type-meta font-semibold whitespace-nowrap text-ink-muted';

/** A body row's line: the fine line under it, none under the last. */
export const staffTableRowLine = 'border-b border-border last:border-b-0';

/** A body row whose cells start at the top (most tables). */
export const staffTableRow = `${staffTableRowLine} align-top`;

/** A body cell. */
export const staffTableCell = 'px-4 py-3';

/** A column name in a table with many columns (the story list): 12 px each side instead of 16. */
export const staffTableHeadingTight =
  'px-3 py-3 text-left type-meta font-semibold whitespace-nowrap text-ink-muted';

/** A body cell in a table with many columns. */
export const staffTableCellTight = 'px-3 py-3';
