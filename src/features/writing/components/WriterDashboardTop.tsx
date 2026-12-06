/**
 * WriterDashboardTop: the upper half of Writing (story S1-E3-07; board D01, NEWLOOK-7a; user story
 * 5.1): "How readers respond" (the sky card, DashboardTotals), then "Followers over time" and "Not
 * published yet" in two framed boxes side by side from 1024 px, 20 px apart (kit .g2c), one column
 * below, then the page's first advert (slot write_wide, which staff turn off or book in Sponsors ›
 * Placements).
 *
 * Before any chapter is out only "Not published yet" shows: the figures and the followers line
 * would be a row of zeros (board D04, user story 5.4).
 * Who uses it: YourWritingPage, once the writer has a story. What it calls: DashboardTotals,
 * FollowersChart, NotPublishedYet and PageAdSlot; the numbers come in from useWriterDashboard.
 */
import { PageAdSlot } from '@/features/ads/components/PageAdSlot';

import type { DashboardPeriod, WriterDashboard } from '../api/dashboard';

import { DashboardTotals } from './DashboardTotals';
import { FollowersChart } from './FollowersChart';
import { NotPublishedYet } from './NotPublishedYet';

/** What the upper half needs. */
export interface WriterDashboardTopProps {
  dashboard: WriterDashboard;
  /** Whether any chapter has been out; the reader figures start then. */
  hasChapterOut: boolean;
  period: DashboardPeriod;
  onPeriodChange: (period: DashboardPeriod) => void;
  /** Story titles by slug, for the draft rows. */
  storyTitles: Map<string, string>;
}

/**
 * Renders the upper half.
 *
 * @param props - the numbers, whether a chapter is out, the period and the story titles
 * @returns the sections
 */
export function WriterDashboardTop({
  dashboard,
  hasChapterOut,
  period,
  onPeriodChange,
  storyTitles,
}: WriterDashboardTopProps) {
  // Step 1: nothing out yet, so the drafts are the only thing worth showing.
  if (!hasChapterOut) {
    return <NotPublishedYet chapters={dashboard.chapters} storyTitles={storyTitles} />;
  }
  // Step 2: the figures, the followers box beside the drafts, then the first advert.
  return (
    <>
      <DashboardTotals dashboard={dashboard} period={period} onPeriodChange={onPeriodChange} />
      <div className="grid items-start gap-5 min-[1024px]:grid-cols-2">
        <FollowersChart />
        <NotPublishedYet chapters={dashboard.chapters} storyTitles={storyTitles} />
      </div>
      <PageAdSlot pageKey="write" position={1} className="w-full" />
    </>
  );
}
