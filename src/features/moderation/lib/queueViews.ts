/**
 * queueViews: the Report queue's two shared views and the step between the queue's filters and a
 * saved view's texts (story S1-E11-54, STAFF-6; staff redesign approved by Robert, 27 Nov 2026).
 *
 * A saved view keeps filters as short texts; the queue needs typed filters. A text the queue no
 * longer offers (a tier removed later, a hand-edited row) falls back to "any", so an old view
 * never breaks the page.
 * Who calls it: ModerationQueuePage (the view tabs). What it calls: nothing.
 */
import { Constants } from '@/lib/database.types';

import { defaultQueueFilters, type QueueFilters } from '../api/moderationQueue';

/**
 * Picks a text when it is one of the offered values, else the empty "any".
 *
 * @param offered - what the filter offers
 * @param value - the saved text
 * @returns the value, typed, or ''
 */
function offeredOrAny<Value extends string>(offered: readonly Value[], value: string | undefined) {
  return offered.find((candidate) => candidate === value) ?? '';
}

/**
 * The queue's filters as a saved view keeps them.
 *
 * @param filters - the queue's filters
 * @returns the same choices as texts
 */
export function queueFiltersToView(filters: QueueFilters): Record<string, string> {
  return { ...filters };
}

/**
 * A saved view's texts as the queue's filters.
 *
 * @param saved - the view's filters
 * @returns the queue's filters; anything unknown is "any"
 */
export function queueFiltersFromView(saved: Record<string, string>): QueueFilters {
  const { case_tier, case_status, case_source, report_reason } = Constants.public.Enums;
  return {
    tier: offeredOrAny(case_tier, saved.tier),
    status: offeredOrAny(case_status, saved.status),
    reporterUnder18: offeredOrAny(['yes', 'no'] as const, saved.reporterUnder18),
    source: offeredOrAny(case_source, saved.source),
    reason: offeredOrAny(report_reason, saved.reason),
    claimed: offeredOrAny(['mine', 'anyone', 'nobody'] as const, saved.claimed),
    search: (saved.search ?? '').slice(0, 100),
  };
}

/**
 * The two views every staff member starts with: open cases, and open cases they claimed.
 *
 * @param names - the translated names
 * @returns the shared views
 */
export function sharedQueueViews(names: { open: string; claimedByMe: string }) {
  return [
    { id: 'shared-open', name: names.open, filters: queueFiltersToView(defaultQueueFilters) },
    {
      id: 'shared-claimed-by-me',
      name: names.claimedByMe,
      filters: queueFiltersToView({ ...defaultQueueFilters, claimed: 'mine' }),
    },
  ];
}
