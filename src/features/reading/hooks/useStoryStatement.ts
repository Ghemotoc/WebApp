/**
 * useStoryStatement: puts a story's statement in the footer while its page is on screen
 * (CALM-9s; boards B01 to B06).
 *
 * Who calls it: StoryPage and ChapterReaderPage.
 * What it calls: api/storyStatement.ts → get_link_preview(), then the shell's footer slot
 * (src/app/shell/footerAboutContext.ts). When the read fails, the footer keeps the site's own
 * words: the statement helps search engines, the page never depends on it.
 */
import { useQuery } from '@tanstack/react-query';
import { useMemo } from 'react';

import { useShowInFooter } from '@/app/shell/footerAboutContext';
import { getSupabaseClient } from '@/lib/supabase';

import { fetchStoryStatement, type StoryStatement } from '../api/storyStatement';

/**
 * Loads the statement and hands it to the footer until the page closes.
 *
 * @param storySlug - the story's address, or an empty text while it isn't known
 * @param isStoryShown - true only once the page has the story for this reader. A reader the
 *   story's rating keeps out (an under-16 on a 16+ story, rule 18) or a missing story gets the
 *   site's own words, so the footer never says what the page itself won't show
 * @param chapterName - the chapter's heading in the reader, for the reader's closing line
 *   (FOOTER-SEO-1); left out on the story page
 */
export function useStoryStatement(
  storySlug: string,
  isStoryShown: boolean,
  chapterName: string | null = null,
): void {
  const statement = useQuery<StoryStatement | null>({
    queryKey: ['story-statement', storySlug],
    enabled: storySlug !== '' && isStoryShown,
    queryFn: async () => {
      const client = await getSupabaseClient();
      if (client === null) throw new Error('The app is not connected to its database.');
      return fetchStoryStatement(client, storySlug);
    },
  });
  // Step 2: in the reader, the statement names the chapter. Kept as one object until the data or
  // the chapter changes, so the footer isn't told again on every render.
  const shown = useMemo(() => {
    const data = statement.data ?? null;
    return data === null || chapterName === null ? data : { ...data, chapterName };
  }, [statement.data, chapterName]);
  // Step 3: the footer shows the statement only while the story itself is on the page.
  useShowInFooter(isStoryShown ? shown : null);
}
