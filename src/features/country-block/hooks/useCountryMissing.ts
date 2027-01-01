/**
 * useCountryMissing: whether a chapter stayed empty only because the reader's country isn't known
 * yet, so the page says "try again" instead of "not available" (story S1-E5-51).
 *
 * Who calls it: ChapterMissing (src/features/reading), once the chapter's own read, sent twice,
 * answered nothing. What it calls: api/unavailableHere.ts → story_needs_country().
 */
import { useQuery } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';

import { fetchNeedsCountry } from '../api/unavailableHere';

/**
 * Asks the database.
 *
 * @param storySlug - the story's address
 * @returns isMissing (true when only the country is missing) and isSettled (true once there is an
 *   answer or a failure); a failed ask counts as "not missing"
 */
export function useCountryMissing(storySlug: string) {
  const answer = useQuery({
    queryKey: ['story-needs-country', storySlug],
    queryFn: async () => fetchNeedsCountry(await requireClient(), storySlug),
  });
  return { isMissing: answer.data === true, isSettled: answer.isSuccess || answer.isError };
}
