/**
 * The series hooks (story PREMIUM-2a; boards E39, E40 and B20): the writer's series, one series'
 * Atlas home with its changes, the reader's series page, a story page's "Book 2 of …" line and the
 * series of a finished story.
 *
 * Who calls it: AtlasHomePage, MakeSeriesDialog, SeriesAtlasPage, PublicSeriesPage,
 * StorySeriesLine and the reader's StoryEndWayOn. What it calls: api/series.ts through TanStack Query.
 */
import { useQuery, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import {
  createSeries,
  fetchMySeries,
  fetchPublicSeries,
  fetchSeriesAtlas,
  fetchSeriesSuggestions,
  fetchStorySeriesLine,
  seriesChangers,
  type MySeries,
  type PublicSeries,
  type SeriesAtlas,
  type SeriesSuggestion,
  type StorySeriesLine,
} from '../api/series';

/** Every series query starts with this, so one change refreshes them all. */
const seriesKey = 'atlas-series';

/**
 * Follows the writer's series, the old plans' suggestions, and makes a new series.
 *
 * @returns series and suggestions (undefined while loading), loadFailed and create()
 */
export function useMySeries() {
  const { userId } = useSession();
  const queryClient = useQueryClient();
  const series = useQuery<MySeries[]>({
    queryKey: [seriesKey, 'mine', userId],
    enabled: userId !== null,
    queryFn: async () => fetchMySeries(await requireClient()),
  });
  const suggestions = useQuery<SeriesSuggestion[]>({
    queryKey: [seriesKey, 'suggestions', userId],
    enabled: userId !== null,
    queryFn: async () => fetchSeriesSuggestions(await requireClient()),
  });

  /** Makes the series, then refreshes every series answer; returns its address. */
  async function create(name: string, storyIds: string[]): Promise<string> {
    const slug = await createSeries(await requireClient(), name, storyIds);
    await queryClient.invalidateQueries({ queryKey: [seriesKey] });
    return slug;
  }

  return {
    series: series.data,
    suggestions: suggestions.data,
    loadFailed: series.isError,
    create,
  };
}

/**
 * Follows one series' Atlas home and offers its changes (board E40).
 *
 * @param seriesSlug - the series' address
 * @returns atlas (undefined while loading, null when not found), loadFailed and change()
 */
export function useSeriesAtlas(seriesSlug: string) {
  const { userId } = useSession();
  const queryClient = useQueryClient();
  const query = useQuery<SeriesAtlas | null>({
    queryKey: [seriesKey, 'atlas', userId, seriesSlug],
    enabled: userId !== null,
    queryFn: async () => fetchSeriesAtlas(await requireClient(), seriesSlug),
  });

  /**
   * Runs one change, then refreshes every series answer (the list, this page, the reader page).
   *
   * @param apply - the change, given the changers for this series
   * @throws AtlasChangeError when the database refuses
   */
  async function change(apply: (changers: ReturnType<typeof seriesChangers>) => Promise<void>) {
    await apply(seriesChangers(await requireClient(), seriesSlug));
    await queryClient.invalidateQueries({ queryKey: [seriesKey] });
  }

  return { atlas: query.data, loadFailed: query.isError, change };
}

/**
 * Follows the reader's series page (board B20); signed out readers see it too.
 *
 * @param seriesSlug - the series' address
 * @returns page (undefined while loading, null when not found) and loadFailed
 */
export function usePublicSeries(seriesSlug: string) {
  const { userId, isKnown } = useSession();
  const query = useQuery<PublicSeries | null>({
    queryKey: [seriesKey, 'public', userId, seriesSlug],
    enabled: isKnown,
    queryFn: async () => fetchPublicSeries(await requireClient(), seriesSlug),
  });
  return { page: query.data, loadFailed: query.isError };
}

/**
 * Follows "Book 2 of …" for a story page.
 *
 * @param storySlug - the story's address
 * @returns the line, or null (also while loading or when it can't be read: the line is extra)
 */
export function useStorySeriesLine(storySlug: string): StorySeriesLine | null {
  const { userId, isKnown } = useSession();
  const query = useQuery<StorySeriesLine | null>({
    queryKey: [seriesKey, 'line', userId, storySlug],
    enabled: isKnown && storySlug !== '',
    queryFn: async () => fetchStorySeriesLine(await requireClient(), storySlug),
  });
  return query.data ?? null;
}

/**
 * Follows the series a story is in, with the books this reader may see (S1-E21-06). It asks for
 * the line first, because most stories are in no series and then one short answer is enough.
 *
 * @param storySlug - the story's address
 * @returns series (null when there is none, or when it can't be read: the next book is extra) and
 *   isLoading, which ends at the first failure, so nobody waits for the tries that follow
 */
export function useStorySeries(storySlug: string): {
  series: PublicSeries | null;
  isLoading: boolean;
} {
  const { userId, isKnown } = useSession();
  const query = useQuery<PublicSeries | null>({
    queryKey: [seriesKey, 'of-story', userId, storySlug],
    enabled: isKnown && storySlug !== '',
    queryFn: async () => {
      const client = await requireClient();
      const line = await fetchStorySeriesLine(client, storySlug);
      return line === null ? null : fetchPublicSeries(client, line.seriesSlug);
    },
  });
  return { series: query.data ?? null, isLoading: query.isPending && query.failureCount === 0 };
}
