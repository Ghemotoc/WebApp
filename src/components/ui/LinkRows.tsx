/**
 * LinkRows: the Row, the third of the three kinds of card (story S1-E20-08a, design review of
 * 31 Dec 2026, system 6, board R6-Cards; approved by Robert, 31 Dec 2026).
 *
 * A Row is one of many in a list: a Help page, a guide, a forum. It has no box. A 1 px line stands
 * between two rows, the words are in ink, an arrow stands at the end, and the whole row is the
 * link, at least 48 px tall. Each row is a plain link in the page, so search engines follow it.
 * The row of the page that is open is no link: it says so in words where the others have the arrow.
 * Who uses it: the member pages move to it area by area (Help in S1-E20-04, S1-E20-08b).
 * The story page's "More like this" and "Editions" use it since S1-E20-13.
 * What it calls: React Router's Link and ChevronRightIcon.
 */
import type { ReactNode } from 'react';
import { Link } from 'react-router';

import { ChevronRightIcon } from '@/components/icons/ChevronRightIcon';

/** One row. */
export interface LinkRow {
  /** Where the row leads, inside the site. No two rows of a list lead to the same place. */
  to: string;
  /** The row's words. */
  label: ReactNode;
  /** One short line under the words, when the words alone don't say enough. */
  line?: ReactNode;
  /** A small tile before the words, such as a forum's icon; decoration only. */
  leading?: ReactNode;
  /** The language of the words, when it isn't the page's (from languageAttributes). */
  languageProps?: { lang?: string; dir?: 'ltr' | 'rtl' };
  /** Set for the page that is open: these words ("Reading now") replace the link and its arrow. */
  openNow?: string;
  /** Runs when the row is pressed, before its page opens. */
  onPress?: () => void;
}

/** The look of a row, link or not. */
const rowClasses = 'flex min-h-12 items-center justify-between gap-4 py-2';

/**
 * The tile, the words and the line under them.
 *
 * @returns the left part of a row
 */
function RowWords({ label, line, leading }: LinkRow) {
  return (
    <span className="flex min-w-0 items-center gap-4">
      {leading}
      <span className="flex min-w-0 flex-col gap-1">
        <span className="type-body wrap-anywhere text-ink group-hover:underline">{label}</span>
        {line !== undefined && <span className="type-meta">{line}</span>}
      </span>
    </span>
  );
}

/**
 * One row: a link across its whole width, or plain words for the page that is open.
 *
 * @returns the row
 */
function Row(row: LinkRow) {
  if (row.openNow !== undefined) {
    return (
      <span aria-current="page" className={rowClasses}>
        <RowWords {...row} />
        <span className="shrink-0 type-meta text-ink-muted">{row.openNow}</span>
      </span>
    );
  }
  return (
    <Link
      to={row.to}
      onClick={row.onPress}
      className={`group ${rowClasses} text-ink no-underline hover:text-ink`}
    >
      <RowWords {...row} />
      {/* The arrow points the other way in a language that reads from right to left. */}
      <ChevronRightIcon
        size={16}
        aria-hidden="true"
        className="shrink-0 text-ink-muted rtl:-scale-x-100"
      />
    </Link>
  );
}

/**
 * Renders the rows.
 *
 * @param props.rows - the rows, in order
 * @returns the list, or nothing when there are no rows (the page then shows CardEmpty)
 */
export function LinkRows({ rows }: { rows: readonly LinkRow[] }) {
  if (rows.length === 0) return null;
  return (
    <ul className="m-0 flex list-none flex-col divide-y divide-hairline p-0">
      {rows.map((row) => (
        <li key={row.to} {...row.languageProps}>
          <Row {...row} />
        </li>
      ))}
    </ul>
  );
}
