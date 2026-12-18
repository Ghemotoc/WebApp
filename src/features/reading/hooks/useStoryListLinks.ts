/**
 * useStoryListLinks: the saved-search pages a story leads to, for "More like this" (MORELINKS-1).
 *
 * Who calls it: components/StoryMoreLinks.tsx. What it calls: api/storyListLinks.ts. The lists
 * change at most once an hour (a new story fills a page), so one read per visit is enough. A
 * failed read shows nothing: the links are extra, and the page works without them.
 */
import { useQuery } from '@tanstack/react-query';

import { getSupabaseClient } from '@/lib/supabase';
import type { SavedSearchParts } from '@/lib/savedSearch';

import { fetchStoryListLinks } from '../api/storyListLinks';

/**
 * Loads the links.
 *
 * @param storySlug - the story's address
 * @returns the links' filters, empty while loading, after a failure or when there are none
 */
export function useStoryListLinks(storySlug: string): SavedSearchParts[] {
  const query = useQuery<SavedSearchParts[]>({
    queryKey: ['story-list-links', storySlug],
    enabled: storySlug !== '',
    staleTime: 10 * 60 * 1000,
    retry: false,
    queryFn: async () => {
      const client = await getSupabaseClient();
      if (client === null) return [];
      try {
        return await fetchStoryListLinks(client, storySlug);
      } catch (error) {
        // Say so in the console only: the page doesn't need the links to work.
        console.warn('The list links were not shown.', error);
        return [];
      }
    },
  });
  return query.data ?? [];
}
