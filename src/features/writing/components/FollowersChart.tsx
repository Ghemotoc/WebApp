/**
 * FollowersChart: "Followers over time" on Writing, a line graph in a framed box (bundle CALM-7b;
 * Robert, 20 Nov 2026, 12:07 UTC: "followers as a line graph with a time range menu, like
 * LinkedIn"; board D01's first `.lbox`, NEWLOOK-7a).
 *
 * Board values: the box (1 px line, 16 px corners, 24 px inside), the heading "Followers over time"
 * in Literata 20/26, then a row with the time range switch at the left (7 days, 30 days, 90 days,
 * 12 months; 90 when the page opens, not saved) and the Chart / Table switch at the right (kit
 * .seg), then the line, whose last point names the total ("301 followers"). With "Table" chosen
 * the numbers show as a table instead; with "Chart" the same table stays for screen readers, so the
 * drawing is never the only place a number lives.
 * Who uses it: WriterDashboardTop. What it calls: useFollowersLine → writer_followers_line(), and
 * FollowersLinePlot and FollowersTable to draw it.
 */
import { useState } from 'react';

import { CompactSegments } from '@/components/ui/CompactSegments';
import { Notice } from '@/components/ui/Notice';

import {
  defaultFollowersRange,
  followersRanges,
  stepOf,
  type FollowersRange,
} from '../api/followersLine';
import { useFollowersLine } from '../hooks/useFollowersLine';
import { useYourWritingTranslation } from '../registerYourWritingTranslations';

import { FollowersLinePlot } from './FollowersLinePlot';
import { FollowersTable } from './FollowersTable';

/** How the numbers show: the line, or the table. */
type FollowersView = 'chart' | 'table';

/** The two switches over the line: the time range at the left, Chart / Table at the right. */
function FollowersSwitches({
  range,
  onRangeChange,
  view,
  onViewChange,
}: {
  range: FollowersRange;
  onRangeChange: (range: FollowersRange) => void;
  view: FollowersView;
  onViewChange: (view: FollowersView) => void;
}) {
  const { t } = useYourWritingTranslation();
  return (
    <div className="flex flex-wrap items-center justify-between gap-3">
      <CompactSegments
        legend={t('yourWriting:dashboard.followers.rangeLabel')}
        name="followers-range"
        options={followersRanges.map((days) => ({
          value: String(days),
          label: t(`yourWriting:dashboard.followers.rangesShort.${days}`),
        }))}
        value={String(range)}
        onChange={(value) => {
          // Only the four offered values come back from the switch.
          const chosen = followersRanges.find((days) => String(days) === value);
          if (chosen !== undefined) onRangeChange(chosen);
        }}
      />
      <CompactSegments
        legend={t('yourWriting:dashboard.followers.viewLabel')}
        name="followers-view"
        options={[
          { value: 'chart', label: t('yourWriting:dashboard.followers.chart') },
          { value: 'table', label: t('yourWriting:dashboard.followers.table') },
        ]}
        value={view}
        onChange={onViewChange}
      />
    </div>
  );
}

/**
 * Renders the box.
 *
 * @returns the section
 */
export function FollowersChart() {
  const { t } = useYourWritingTranslation();
  // Step 1: the range (90 days when the page opens; not saved), the view and the points.
  const [range, setRange] = useState<FollowersRange>(defaultFollowersRange);
  const [view, setView] = useState<FollowersView>('chart');
  const { points, loadFailed } = useFollowersLine(range);
  const step = stepOf(range);
  // Step 2: the heading, the switches, then the line (with its hidden table) or the table.
  return (
    <section
      aria-labelledby="dashboard-followers-heading"
      className="flex min-w-0 flex-col gap-4 rounded-card border border-border p-5 sm:p-6"
    >
      <h2 id="dashboard-followers-heading" className="m-0 type-subheading text-ink-heading">
        {t('yourWriting:dashboard.followers.boxHeading')}
      </h2>
      <FollowersSwitches
        range={range}
        onRangeChange={setRange}
        view={view}
        onViewChange={setView}
      />
      {loadFailed && (
        <Notice tone="error">{t('yourWriting:dashboard.followers.loadFailed')}</Notice>
      )}
      {points !== null && view === 'chart' && (
        <figure className="m-0">
          <FollowersLinePlot points={points} step={step} range={range} />
          <FollowersTable points={points} step={step} range={range} />
        </figure>
      )}
      {points !== null && view === 'table' && (
        <FollowersTable points={points} step={step} range={range} isVisible />
      )}
    </section>
  );
}
