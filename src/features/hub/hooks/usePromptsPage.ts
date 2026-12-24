/**
 * usePromptsPage: the prompts and their stories for /prompts, in the page's language (S1-E11-107).
 *
 * Who calls it: PromptsPage. What it calls: api/promptsPage.ts → prompts_page(). A visitor's first
 * answer arrives with the page (server/start-data.ts).
 */
import { useQuery } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';
import { storyListQueryKey } from '@/features/discovery/hooks/useStoryShelf';

import { fetchPromptsPage } from '../api/promptsPage';

/**
 * Follows the page's prompts.
 *
 * @returns the query: data is the prompts in the page's order
 */
export function usePromptsPage() {
  const { userId } = useSession();
  const { i18n } = useTranslation();
  const { language } = i18n;
  return useQuery({
    // Under the story lists' key, so blocking a writer refreshes these rows too.
    queryKey: [storyListQueryKey, 'prompts-page', userId, language],
    queryFn: async () => fetchPromptsPage(await requireClient(), language),
  });
}
