/**
 * DashboardTotals: "How readers respond", the sky card at the top of Writing (story S1-E3-07;
 * board D01's `.ccard.cc-sky.respond`, NEWLOOK-7a; user story 5.1).
 *
 * The card: the sky fill with Revolver words, 16 px corners (the kit's 20 px card corner follows
 * Home's sky card, FeaturedBand) and 32 px inside; the heading as the kicker ("HOW READERS
 * RESPOND") with the Last 30 days / All time switch at its right (CompactSegments, kit .seg); then
 * four figures in a row (two a line on phones): a meta label, the number in Literata 600 at the
 * title size (the kit's 40/44 is off the type scale, so type-title 34/38) and, over the last 30
 * days, the change on the month before ("up 18% on the month before", then "up 9%"); then one meta
 * line saying writers never see who read and that small numbers show as "fewer than 5".
 * The figures are Reads, Readers, Likes and Notes. Readers and the changes come with the
 * NEWLOOK-7a database part: until writer_dashboard() sends them, the Readers figure stays out and
 * no change line shows (docs/board-fixes.md). Notes counts the comments on the chapters until
 * paragraph notes join the total in the same database part.
 * A count from fewer than 5 readers reads "fewer than 5" (criterion 2); the numbers are totals,
 * never a list of readers (criterion 3).
 * Who uses it: WriterDashboardTop. Its numbers come from useWriterDashboard (writer_dashboard()).
 */
import type { TFunction } from 'i18next';

import { CompactSegments } from '@/components/ui/CompactSegments';
import { FactTip } from '@/components/ui/FactTip';

import type { DashboardChanges, DashboardPeriod, WriterDashboard } from '../api/dashboard';
import { formatShownCount } from '../lib/dashboardNumbers';
import { useYourWritingTranslation } from '../registerYourWritingTranslations';

/** One figure: label, value and the change line (empty when none shows). */
interface Figure {
  label: string;
  value: string;
  change: string;
  /** True when the value is words ("fewer than 5"), which take a smaller size than a number. */
  isWords: boolean;
}

/**
 * The change line under a figure: "up 18% on the month before" under the first, "up 9%" under the
 * others (board D01); nothing for all time or while the database part isn't there.
 *
 * @param change - the change in whole percent, or null
 * @param isFirst - whether this is the first figure, which says what it compares with
 * @param t - the writing translations
 * @returns the words, or an empty string
 */
function changeWords(change: number | null, isFirst: boolean, t: TFunction<'writing'>): string {
  if (change === null) return '';
  if (change === 0) return t('yourWriting:dashboard.totals.same');
  const direction = change > 0 ? 'up' : 'down';
  const key = isFirst ? `${direction}First` : direction;
  return t(`yourWriting:dashboard.totals.${key}`, { value: Math.abs(change) });
}

/**
 * The four figures' words and numbers, in the board's order.
 *
 * @param dashboard - the numbers
 * @param language - the interface language
 * @param t - the writing translations
 * @returns the figures; Readers only once the database sends it
 */
function figuresFor(
  dashboard: WriterDashboard,
  language: string,
  t: TFunction<'writing'>,
): Figure[] {
  const fewer = t('yourWriting:dashboard.fewerThanFive');
  const { totals } = dashboard;
  // The changes compare with the month before, so they show only over the last 30 days.
  const changes = dashboard.period === 'last_30_days' ? totals.changes : null;
  const changeOf = (key: keyof DashboardChanges) => (changes === null ? null : changes[key]);
  const rows: { label: string; count: number | null; change: number | null }[] = [
    {
      label: t('yourWriting:dashboard.totals.reads'),
      count: totals.reads,
      change: changeOf('reads'),
    },
  ];
  // Readers joins once the database sends it (the D01 database part).
  if (totals.readers !== undefined) {
    rows.push({
      label: t('yourWriting:dashboard.totals.readers'),
      count: totals.readers,
      change: changeOf('readers'),
    });
  }
  rows.push(
    {
      label: t('yourWriting:dashboard.totals.likes'),
      count: totals.likes,
      change: changeOf('likes'),
    },
    {
      label: t('yourWriting:dashboard.totals.notes'),
      count: totals.comments,
      change: changeOf('notes'),
    },
  );
  return rows.map((row, index) => {
    const value = formatShownCount(row.count, language, fewer);
    return {
      label: row.label,
      value,
      change: changeWords(row.change, index === 0, t),
      isWords: value === fewer,
    };
  });
}

/** One figure under its label (kit .stat): label, number, change. */
function FigureItem({ figure }: { figure: Figure }) {
  return (
    <li className="flex min-w-0 flex-col gap-1">
      <span className="type-meta text-on-card">{figure.label}</span>
      <span
        className={
          figure.isWords
            ? 'font-heading type-heading font-semibold text-on-card'
            : 'font-heading type-title font-semibold text-on-card'
        }
      >
        {figure.value}
      </span>
      {figure.change !== '' && <span className="type-meta text-on-card">{figure.change}</span>}
    </li>
  );
}

/** What the card needs. */
export interface DashboardTotalsProps {
  dashboard: WriterDashboard;
  period: DashboardPeriod;
  onPeriodChange: (period: DashboardPeriod) => void;
}

/**
 * Renders the card.
 *
 * @param props.dashboard - the numbers
 * @param props.period - the chosen period (it can run ahead of the numbers while they load)
 * @param props.onPeriodChange - called with the newly chosen period
 * @returns the section
 */
export function DashboardTotals({ dashboard, period, onPeriodChange }: DashboardTotalsProps) {
  const { t, i18n } = useYourWritingTranslation();
  const figures = figuresFor(dashboard, i18n.language, t);
  return (
    <section
      aria-labelledby="dashboard-totals-heading"
      className="flex flex-col gap-6 rounded-card bg-card-sky p-6 text-on-card sm:p-8"
    >
      <div className="flex flex-wrap items-center justify-between gap-x-6 gap-y-3">
        <h2 id="dashboard-totals-heading" className="m-0 eyebrow-type text-on-card">
          {t('yourWriting:dashboard.totals.heading')}
        </h2>
        <CompactSegments
          legend={t('yourWriting:dashboard.totals.periodLabel')}
          name="dashboard-period"
          options={[
            { value: 'last_30_days', label: t('yourWriting:dashboard.totals.last30Days') },
            { value: 'all', label: t('yourWriting:dashboard.totals.allTime') },
          ]}
          value={period}
          onChange={onPeriodChange}
        />
      </div>
      {/* Four figures in a row from 768 px, two a line on phones (kit .stats4, 24 px apart). */}
      <ul className="m-0 grid list-none grid-cols-2 gap-6 p-0 md:grid-cols-4">
        {figures.map((figure) => (
          <FigureItem key={figure.label} figure={figure} />
        ))}
      </ul>
      {/* "Totals only" with the why in the i (canvas Version 41, board D01). */}
      <FactTip
        className="text-on-card"
        fact={t('yourWriting:dashboard.totals.privacyFact')}
        text={t('yourWriting:dashboard.totals.privacyLine')}
        buttonLabel={t('yourWriting:dashboard.totals.privacyTipLabel')}
      />
    </section>
  );
}
