/**
 * HubWeek: "This week" in the Writers' hub's side column (bundle GAPS-12b; board WritersHub,
 * "Your week", named without the possessive: copy rule, 9 Nov 2026).
 *
 * Four numbers for the last 7 days, two by two in a box, each a number over its words as board A03
 * of the website new look draws them: chapters posted, new reads, notes ("38 notes, 18 on
 * paragraphs": readers' comments, and those left on a paragraph) and followers ("+9 followers, 147
 * in total": new followers, then everyone who follows). A number that comes from fewer than 5
 * people reads "fewer than 5", as on the dashboard (S1-E3-07 criterion 2). "Every number" opens
 * the statistics of every story at /write/stats (S1-E21-01). NEWLOOK-3c added the paragraph and total counts and dropped the
 * "in the last 7 days" line the old board had (board A03 has none).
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

/** The four rows. */
type WeekRowKey = 'chapters' | 'reads' | 'comments' | 'followers';

/** The rows, in the board's order: the locale key and the number each one shows. */
const weekRows: {
  key: WeekRowKey;
  field: 'chaptersPosted' | 'reads' | 'comments' | 'followers';
}[] = [
  { key: 'chapters', field: 'chaptersPosted' },
  { key: 'reads', field: 'reads' },
  { key: 'comments', field: 'comments' },
  { key: 'followers', field: 'followers' },
];

/**
 * The words under one number. Notes and followers carry a second count after a comma when
 * there is one ("notes, 18 on paragraphs", "followers, 147 in total"); a second count of 0 is
 * left out, and one from fewer than 5 people reads "fewer than 5".
 *
 * @param key - which row
 * @param week - the numbers
 * @param words - the translated pieces: t, and "fewer than 5" in the reader's language
 * @returns the words
 */
function weekWords(
  key: WeekRowKey,
  week: HubWeekNumbers,
  words: {
    t: (key: string, values?: Record<string, string>) => string;
    fewer: string;
    language: string;
  },
): string {
  // Step 1: the second count, if this row has one.
  let second: number | null | undefined;
  if (key === 'comments') second = week.paragraphComments;
  if (key === 'followers') second = week.followersTotal;
  // Step 2: rows without one, or with nothing to say, keep their plain words.
  if (second === undefined || second === 0) return words.t(`hub.week.${key}`);
  const shown = formatShownCount(second, words.language, words.fewer);
  // Step 3: the words with the count in them.
  if (key === 'comments') return words.t('hub.week.commentsOnParagraphs', { paragraphs: shown });
  return words.t('hub.week.followersInTotal', { total: shown });
}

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
 * right opens the statistics of every story.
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
        <Link to="/write/stats" className={buttonClassName({ variant: 'text' })}>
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
              <dt className="type-meta text-ink-muted">
                {weekWords(row.key, week, { t, fewer: fewerThanFive, language: i18n.language })}
              </dt>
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
            </div>
          ))}
        </dl>
      )}
    </section>
  );
}
