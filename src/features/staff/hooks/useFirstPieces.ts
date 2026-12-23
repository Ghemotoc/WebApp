/**
 * useFirstPieces: the first pieces that wait for a comment (story S1-E15-08).
 *
 * Who calls it: components/metrics/FirstPiecesSection.tsx. What it calls: api/firstPieces.ts.
 * It reads again each time the page opens, so a piece somebody answered is gone.
 */
import { useQuery } from '@tanstack/react-query';

import { getSupabaseClient } from '@/lib/supabase';

import { fetchFirstPieces, type FirstPiecesWaiting } from '../api/firstPieces';
import { MarchNumbersError } from '../api/marchNumbers';

/**
 * Loads the list.
 *
 * @returns the pieces (null while loading or after a failure) and whether the read failed
 */
export function useFirstPieces(): { waiting: FirstPiecesWaiting | null; hasFailed: boolean } {
  const query = useQuery<FirstPiecesWaiting>({
    queryKey: ['first-pieces-waiting'],
    staleTime: 0,
    retry: false,
    queryFn: async () => {
      // No database settings means nothing can be read.
      const client = await getSupabaseClient();
      if (client === null) throw new MarchNumbersError('unreachable');
      return fetchFirstPieces(client);
    },
  });
  return { waiting: query.data ?? null, hasFailed: query.isError };
}
