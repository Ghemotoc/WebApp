/**
 * usePageSearchWords and useSavePageSearchWords: the data behind "Page titles and descriptions" on
 * Staff › Website › Search and sharing (bundle SEO-META-1).
 *
 * Who calls them: PageSearchWordsSection.
 * What they call: api/staff/pageSearchWords.ts. After a change the staff list is read again.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';

import {
  fetchPageSearchWords,
  savePageSearchWords,
  type PageSearchWordsChange,
} from '../api/staff/pageSearchWords';

/** The staff list's query key. */
const pageSearchWordsKey = ['staff-page-search-words'] as const;

/**
 * Every saved page's words.
 *
 * @returns the query; its error is a PageSearchWordsError
 */
export function usePageSearchWords() {
  return useQuery({
    queryKey: pageSearchWordsKey,
    retry: false,
    queryFn: async () => fetchPageSearchWords(await requireClient()),
  });
}

/**
 * Writes, changes or clears a page's words in one language.
 *
 * @returns the mutation; its error is a PageSearchWordsError
 */
export function useSavePageSearchWords() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (change: PageSearchWordsChange) =>
      savePageSearchWords(await requireClient(), change),
    onSuccess: async () => {
      await queryClient.invalidateQueries({ queryKey: pageSearchWordsKey });
    },
  });
}
