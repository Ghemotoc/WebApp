/**
 * useStatsView: a Story stats section's Chart or Table choice, starting on the chart (story
 * PREMIUM-4; board D22's "Chart · Table" switches).
 * Who calls it: the sections with a switch (StatsPlaces, StatsHours, StatsReadThrough,
 * StatsSources). What it calls: React's state.
 */
import { useState } from 'react';

/** How a section shows its numbers. */
export type StatsView = 'chart' | 'table';

/**
 * The choice and its setter.
 *
 * @returns [view, setView]
 */
export function useStatsView() {
  return useState<StatsView>('chart');
}
