/**
 * HubWeek: "This week" in the Writers' hub's side column (bundle GAPS-12b; board WritersHub,
 * "Your week", named without the possessive: copy rule, 9 Nov 2026).
 *
 * Four numbers for the last 7 days, two by two in a box: chapters posted, reads, comments and new
 * followers (user story 1.3; NEWLOOK-3c, board A03 of the website new look). A number
 * that comes from fewer than 5 people reads "fewer than 5", as on the dashboard (S1-E3-07
 * criterion 2). "Every number" opens the full statistics on /write.
 * HUBMATCH-3 (Robert, 28 Nov 2026): the board's labels (Chapters posted, New reads, Comments,
 * Followers), new followers shown as "+9", and a small line under the chapters ("in the last 7
 * days"). The board's other lines ("across 6 chapters", "18 on paragraphs", "147 in all") need
 * counts my_week_numbers() doesn't give yet, so they are a follow-up with their own migration.
 * Who shows it: WritersHubPage. What it calls: useHubWeek → my_week_numbers();
 * formatShownCount from the writing feature, so both screens write numbers the same way.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { formatShownCount } from '@/features/writing/lib/dashboardNumbers';

import type { HubWeek as HubWeekNumbers } from '../api/hubWeek';
import { useHubWeek } from '../hooks/useHubWeek';
import { useHubTranslation } from '../registerHubTranslations';

/** The rows, in the board's order: the locale key and the number each one shows. */
const weekRows: {
  key: 'chapters' | 'reads' | 'comments' | 'followers';
  field: keyof HubWeekNumbers;
}[] = [
  { key: 'chapters', field: 'chaptersPosted' },
  { key: 'reads', field: 'reads' },
  { key: 'comments', field: 'comments' },
  { key: 'followers', field: 'followers' },
];

/**
 * Writes one number as the board does: new followers carry a plus sign ("+9"), because they are
 * people added this week; the others are plain counts.
 *
 * @param key - which row
 * @param shown - the number already written for the reader's language ("9", "fewer than 5")
 * @param value - the raw count, or null when it is hidden
 * @returns the text to show
 */
function weekNumberText(key: string, shown: string, value: number | null): string {
  // Only a real, positive follower count gets the plus; "fewer than 5" stays as words.
  if (key === 'followers' && value !== null && value > 0) return `+${shown}`;
  return shown;
}

/**
 * Renders the four numbers two by two in a box (board A03 of the website new look, kit .lbox and
 * .stats2: the number in Literata 28/34 over its label in meta). "Every number" at the heading's
 * right opens the full statistics on /write.
 *
 * @returns the section
 */
export function HubWeek() {
  const { t, i18n } = useHubTranslation();
  const { week, loadFailed } = useHubWeek();
  const fewerThanFive = t('hub.week.fewerThanFive');
  return (
    <section
      aria-labelledby="hub-week"
      className="flex flex-col gap-4 rounded-card border border-hairline bg-paper p-6"
    >
      <div className="flex items-baseline justify-between gap-4">
        <h2 id="hub-week" className="m-0 type-subheading text-ink-heading">
          {t('hub.week.eyebrow')}
        </h2>
        <Link to="/write" className={buttonClassName({ variant: 'text' })}>
          {t('hub.week.seeStatistics')}
        </Link>
      </div>
      {loadFailed && <Notice tone="error">{t('hub.week.loadFailed')}</Notice>}
      {week !== null && (
        <dl className="m-0 grid grid-cols-2 gap-4">
          {weekRows.map((row) => (
            <div key={row.key} className="flex flex-col gap-1">
              {/* The label comes first for screen readers (a dt before its dd); order-first
                  draws the number above it, as the board does. */}
              <dt className="type-meta text-ink-muted">{t(`hub.week.${row.key}`)}</dt>
              {/* A number in Literata; "fewer than 5" (a total from fewer than five people, kept
                  hidden) reads as words, so it takes the label size instead. */}
              <dd
                className={
                  week[row.field] === null
                    ? 'order-first m-0 type-label text-ink-heading'
                    : 'order-first m-0 font-heading type-h2 text-ink-heading'
                }
              >
                {weekNumberText(
                  row.key,
                  formatShownCount(week[row.field], i18n.language, fewerThanFive),
                  week[row.field],
                )}
              </dd>
              {/* The small line under the label; only chapters has one until the other counts
                  exist (see the header). */}
              {row.key === 'chapters' && (
                <dd className="m-0 type-meta text-ink-muted">{t('hub.week.chaptersLine')}</dd>
              )}
            </div>
          ))}
        </dl>
      )}
    </section>
  );
}
