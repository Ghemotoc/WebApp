/**
 * StatsTotals: the row of totals at the top of Story stats (story PREMIUM-4).
 *
 * Premium (board D22): Reads, Readers who finished, Likes, Comments and New followers, each with
 * "up 18% on the period before" when the writer compares; a change is shown only when both
 * periods have 5 or more. Free (board D23): Reads, Read to the end (a share), Shares and
 * Followers, the numbers the dashboard already gives.
 * Who uses it: StoryStatsBody. What it calls: formatShownCount and formatShownPercent from the
 * writer dashboard, so both pages write numbers the same way.
 */
import { formatShownCount, formatShownPercent } from '@/features/writing/lib/dashboardNumbers';
import { cn } from '@/lib/utils';

import type { ComparedTotal, StoryStats } from '../api/storyStats';
import { useStoryStatsTranslation } from '../registerStoryStatsTranslations';

/** One tile's words. */
interface TotalTile {
  label: string;
  value: string;
  /** The change line, or null when there is none to show. */
  change: string | null;
}

/** The change line under a total, or null when the writer isn't comparing. */
function useChangeLine() {
  const { t } = useStoryStatsTranslation();
  return (total: ComparedTotal, isComparing: boolean): string | null => {
    if (!isComparing) return null;
    // A change from fewer than 5 on either side is never shown.
    if (total.change === null) return null;
    if (total.change === 0) return t('totals.same');
    const key = total.change > 0 ? 'totals.up' : 'totals.down';
    return `${total.change > 0 ? '↑' : '↓'} ${t(key, { percent: Math.abs(total.change) })}`;
  };
}

/** The tiles for the writer's plan. */
function useTiles(stats: StoryStats, isComparing: boolean): TotalTile[] {
  const { t, i18n } = useStoryStatsTranslation();
  const changeLine = useChangeLine();
  const fewer = t('fewerThanFive');
  const count = (value: number | null) => formatShownCount(value, i18n.language, fewer);
  const { totals } = stats;
  // Step 1: a free writer sees the dashboard's four numbers, with no comparison.
  if (!stats.deep) {
    return [
      { label: t('totals.reads'), value: count(totals.reads.now), change: null },
      {
        label: t('totals.finishedPercent'),
        value: formatShownPercent(totals.finishedPercent, i18n.language, fewer),
        change: null,
      },
      { label: t('totals.shares'), value: count(totals.shares.now), change: null },
      { label: t('totals.followersFree'), value: count(totals.followers.now), change: null },
    ];
  }
  // Step 2: premium shows five totals, each with its change on the period before.
  const keys = ['reads', 'finished', 'likes', 'comments', 'followers'] as const;
  return keys.map((key) => ({
    label: t(`totals.${key}`),
    value: count(totals[key].now),
    change: changeLine(totals[key], isComparing),
  }));
}

/**
 * Renders the totals.
 *
 * @param stats - the numbers
 * @param isComparing - true when "Compare with the period before" is ticked (premium)
 * @returns a list of totals
 */
export function StatsTotals({ stats, isComparing }: { stats: StoryStats; isComparing: boolean }) {
  const tiles = useTiles(stats, isComparing);
  return (
    <ul
      id="story-stats-totals"
      className="m-0 grid list-none grid-cols-2 gap-6 p-0 md:grid-cols-3 lg:grid-cols-5"
    >
      {tiles.map((tile) => (
        <li key={tile.label} className="flex min-w-0 flex-col gap-1 border-t border-hairline pt-4">
          <span className="type-meta">{tile.label}</span>
          {/* "fewer than 5" is words, a size smaller than a number, as on the dashboard. */}
          <span
            className={cn(
              'font-heading font-bold text-ink-heading',
              /^\d/.test(tile.value) ? 'type-title' : 'type-heading',
            )}
          >
            {tile.value}
          </span>
          {tile.change !== null && <span className="type-meta">{tile.change}</span>}
        </li>
      ))}
    </ul>
  );
}
