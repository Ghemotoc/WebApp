/**
 * usePromptStories: the stories written from one prompt, for the row under it (S1-E11-105).
 *
 * Who calls it: PromptStories. What it calls: api/promptStories.ts → prompt_stories().
 */
import { useQuery } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';
import { storyListQueryKey } from '@/features/discovery/hooks/useStoryShelf';

import { fetchPromptStories } from '../api/promptStories';

/**
 * Follows a prompt's stories.
 *
 * @param promptId - the prompt
 * @returns the query: data is the row
 */
export function usePromptStories(promptId: string) {
  const { userId } = useSession();
  const { i18n } = useTranslation();
  return useQuery({
    // Under the story lists' key, so blocking a writer refreshes this row too. A story in several
    // languages shows in the page's language, so the language is part of the key.
    queryKey: [storyListQueryKey, 'prompt', promptId, userId, i18n.language],
    enabled: userId !== null,
    queryFn: async () => fetchPromptStories(await requireClient(), promptId),
  });
}
