/**
 * usePostingNumbers: how regularly members post, week by week (story S1-E15-07).
 *
 * Who calls it: components/metrics/PostingSection.tsx. What it calls: api/postingNumbers.ts.
 * The numbers change once a night, so one read per visit is enough.
 */
import { useQuery } from '@tanstack/react-query';

import { getSupabaseClient } from '@/lib/supabase';

import { MarchNumbersError } from '../api/marchNumbers';
import { fetchPostingWeeks, type PostingWeek } from '../api/postingNumbers';

/**
 * Loads the weeks.
 *
 * @returns the weeks (null while loading or after a failure) and whether the read failed
 */
export function usePostingNumbers(): { weeks: PostingWeek[] | null; hasFailed: boolean } {
  const query = useQuery<PostingWeek[]>({
    queryKey: ['posting-numbers'],
    staleTime: 5 * 60 * 1000,
    retry: false,
    queryFn: async () => {
      // No database settings means nothing can be read.
      const client = await getSupabaseClient();
      if (client === null) throw new MarchNumbersError('unreachable');
      return fetchPostingWeeks(client);
    },
  });
  return { weeks: query.data ?? null, hasFailed: query.isError };
}
