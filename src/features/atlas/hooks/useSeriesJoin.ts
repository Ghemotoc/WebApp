/**
 * "What <book> brings" for one book joining a series (PREMIUM-2c, board E41): reads the choices
 * and applies them.
 *
 * Who calls it: components/SeriesJoinPage.tsx. What it calls: api/seriesJoin.ts through TanStack
 * Query; after Add to the series, every list a series item can show in is read again.
 */
import { useQuery } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import {
  applySeriesJoin,
  fetchSeriesJoinChoices,
  seriesJoinQueryKey,
  type OtherItemChoice,
  type SameNameChoice,
  type SeriesJoinChoices,
} from '../api/seriesJoin';

import { useSeriesItemChangers } from './useSeriesItems';

/**
 * Follows what one book brings to one series.
 *
 * @param seriesSlug - the series' address
 * @param storySlug - the book's address
 * @returns choices (undefined while loading, null when not found), loadFailed and apply()
 */
export function useSeriesJoin(seriesSlug: string, storySlug: string) {
  const { userId } = useSession();
  const { refresh } = useSeriesItemChangers(storySlug);
  const query = useQuery<SeriesJoinChoices | null>({
    queryKey: seriesJoinQueryKey(userId, seriesSlug, storySlug),
    queryFn: async () => fetchSeriesJoinChoices(await requireClient(), seriesSlug, storySlug),
    enabled: userId !== null && seriesSlug !== '' && storySlug !== '',
    // Forgotten once the page closes, so a later visit never starts from choices already applied.
    gcTime: 0,
  });

  /**
   * Add to the series: applies every choice, then reads the lists again.
   *
   * @param choices - the pairs' and the other items' choices
   * @throws AtlasChangeError when the database refuses (hint premium once premium closes)
   */
  async function apply(choices: { sameName: SameNameChoice[]; items: OtherItemChoice[] }) {
    await applySeriesJoin(await requireClient(), seriesSlug, storySlug, choices);
    // The book's items moved or merged, so its lists are out of date. This page's own answer is
    // left as it is: the writer leaves the page now, and its cache goes with it (gcTime 0).
    await refresh();
  }

  return { choices: query.data, loadFailed: query.isError, apply };
}
