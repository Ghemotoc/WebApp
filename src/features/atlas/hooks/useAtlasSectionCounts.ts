/**
 * useAtlasSectionCounts: the numbers beside the Story Atlas sections (NEWLOOK-8a, boards E21 to
 * E34).
 *
 * Who calls it: AtlasSectionNav. What it calls: api/sectionCounts.ts → atlas_section_counts().
 * The counts are a guide, not the content, so while they load or if they fail the menu simply
 * shows no numbers; every page reads its own items and stays right.
 */
import { useQuery } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import {
  atlasSectionCountsQueryKey,
  fetchAtlasSectionCounts,
  type AtlasSectionCounts,
} from '../api/sectionCounts';

/**
 * Follows one story's counts.
 *
 * @param slug - the story's address
 * @returns the counts, or undefined while loading, after a failure or for someone else's story
 */
export function useAtlasSectionCounts(slug: string): AtlasSectionCounts | undefined {
  const { userId } = useSession();
  const counts = useQuery<AtlasSectionCounts | null>({
    queryKey: atlasSectionCountsQueryKey(userId, slug),
    enabled: userId !== null && slug !== '',
    // Read again each time an Atlas page opens (the frame mounts with it), and after each
    // add on the page itself (useRefreshSectionCounts).
    queryFn: async () => fetchAtlasSectionCounts(await requireClient(), slug),
  });
  return counts.data ?? undefined;
}
