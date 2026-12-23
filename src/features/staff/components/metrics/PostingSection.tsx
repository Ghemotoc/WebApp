/**
 * PostingSection: how regularly members post, under the growth graphs on the staff Metrics page
 * (story S1-E15-07, bundle GROWTH-STATS-2; approved by Robert, 22 Dec 2026).
 *
 * Five numbers, the latest night in figures and the last 26 weeks as lines: regular posters,
 * members who posted this week, new members who publish, second pieces and first pieces answered.
 * Who shows it: MarchNumbersPage. What it calls: usePostingNumbers → admin_posting_numbers().
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { CompactSegments } from '@/components/ui/CompactSegments';
import { Notice } from '@/components/ui/Notice';

import type { PostingWeek } from '../../api/postingNumbers';
import { usePostingNumbers } from '../../hooks/usePostingNumbers';
import { postingMeasures } from '../../lib/postingNumbers';

import { PostingChart } from './PostingChart';
import { PostingTable } from './PostingTable';

/** The chart or table switch and what it shows. */
function PostingWeeks({ weeks }: { weeks: PostingWeek[] }) {
  const { t } = useTranslation('staff');
  const [view, setView] = useState<'chart' | 'table'>('chart');
  return (
    <>
      <CompactSegments
        legend={t('metrics.growth.viewLabel')}
        name="posting-view"
        options={[
          { value: 'chart', label: t('metrics.growth.views.chart') },
          { value: 'table', label: t('metrics.growth.views.table') },
        ]}
        value={view}
        onChange={setView}
      />
      {view === 'chart' && (
        <div className="grid gap-6 lg:grid-cols-2">
          {postingMeasures.map((measure) => (
            <PostingChart key={measure} measure={measure} weeks={weeks} />
          ))}
        </div>
      )}
      <PostingTable weeks={weeks} isVisible={view === 'table'} />
    </>
  );
}

/**
 * Renders the section.
 *
 * @returns the heading and the numbers, a wait, an error or a line before the first count
 */
export function PostingSection() {
  const { t } = useTranslation('staff');
  const { weeks, hasFailed } = usePostingNumbers();
  return (
    <section aria-labelledby="metrics-posting" className="flex min-w-0 flex-col gap-4">
      <div className="flex flex-col gap-1">
        <h2 id="metrics-posting" className="m-0 type-heading text-ink-heading">
          {t('metrics.posting.heading')}
        </h2>
        <p className="m-0 max-w-none type-body text-ink-muted">{t('metrics.posting.intro')}</p>
      </div>
      {hasFailed && <Notice tone="error">{t('metrics.unreachable')}</Notice>}
      {weeks === null && !hasFailed && <p className="m-0 text-ink-muted">{t('metrics.loading')}</p>}
      {weeks?.length === 0 && <p className="m-0 text-ink-muted">{t('metrics.notCountedYet')}</p>}
      {weeks !== null && weeks.length > 0 && <PostingWeeks weeks={weeks} />}
    </section>
  );
}
