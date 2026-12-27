/**
 * useClassicDownload: whether this book has a Download button for this reader (story S1-E5-31).
 *
 * Who calls it: ClassicDownloadButton. What it calls: the public switch `classic_downloads` first,
 * so nothing is asked while it is off, then classic_download() (api/classicDownload.ts).
 */
import { useQuery } from '@tanstack/react-query';

import { useSession } from '@/features/auth/hooks/useSession';
import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';
import type { StoryPageData } from '@/features/reading/api/storyPage';
import { getSupabaseClient } from '@/lib/supabase';

import { fetchClassicDownload, type ClassicDownloadAnswer } from '../api/classicDownload';
import { mayHaveDownload } from '../lib/classicBook';

/**
 * Asks once for each book and reader.
 *
 * @param story - the story page's data
 * @returns the facts, or null while loading, when the answer is no and when it can't be read: then
 *   there is no button and no word about it (Laura, 26 Dec 2026)
 */
export function useClassicDownload(story: StoryPageData): ClassicDownloadAnswer | null {
  const { userId, isKnown } = useSession();
  const isSwitchedOn = useFeatureFlags().isOn('classic_downloads', false);
  const answer = useQuery<ClassicDownloadAnswer | null>({
    queryKey: ['classic-download', story.slug, userId],
    enabled: isKnown && isSwitchedOn && mayHaveDownload(story),
    queryFn: async () => {
      const client = await getSupabaseClient();
      if (client === null) throw new Error('The app is not connected to its database.');
      return fetchClassicDownload(client, story.slug);
    },
  });
  return answer.data ?? null;
}
