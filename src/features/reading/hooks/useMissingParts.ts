/**
 * useMissingParts: the missing parts of a classic collection (boards B21 and B22).
 *
 * Who calls it: StoryPage (the chapter list) and ChapterReading (the reader's Contents). What it
 * calls: api/missingParts.ts → story_missing_parts(). Only classics can have missing parts, so the
 * read runs only for a classic; any other story answers an empty list without asking.
 */
import { useQuery } from '@tanstack/react-query';

import { useSession } from '@/features/auth/hooks/useSession';
import { getSupabaseClient } from '@/lib/supabase';

import { fetchMissingParts, type MissingPart } from '../api/missingParts';

/** No missing parts: a complete work, a writer's story, or a read that hasn't answered yet. */
const noParts: MissingPart[] = [];

/**
 * Loads the parts.
 *
 * @param slug - the story's public address
 * @param isClassic - true for a classic; false skips the read
 * @returns the parts in the work's order (empty while loading, on failure or for no parts)
 */
export function useMissingParts(slug: string, isClassic: boolean): MissingPart[] {
  const { userId, isKnown } = useSession();
  const parts = useQuery<MissingPart[]>({
    queryKey: ['story-missing-parts', slug, userId],
    enabled: isKnown && isClassic && slug !== '',
    // The contents of a classic change only when the library loads more of it.
    staleTime: 10 * 60 * 1000,
    queryFn: async () => {
      const client = await getSupabaseClient();
      if (client === null) throw new Error('The app is not connected to its database.');
      return fetchMissingParts(client, slug);
    },
  });
  // A failed read shows the chapters as before: the missing parts are extra information.
  return parts.data ?? noParts;
}
