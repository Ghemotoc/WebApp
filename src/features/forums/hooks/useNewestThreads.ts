/**
 * useNewestThreads: the newest threads of every forum, in the reader's language (S1-E20-03).
 *
 * Who calls it: NewestThreads. What it calls: api/forumNewest.ts → forum_newest_threads(), which
 * anyone may read. The key starts with forumsQueryKey, so a new thread refreshes the list.
 */
import { useQuery } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import { fetchNewestThreads, type NewestThread } from '../api/forumNewest';

import { forumsQueryKey } from './useForumIndex';

/**
 * Reads the newest threads.
 *
 * @returns threads (null while loading) and loadFailed
 */
export function useNewestThreads() {
  const { i18n } = useTranslation();
  const language = i18n.language;
  // Blocks are per reader, so signing in or out reads again.
  const { userId } = useSession();
  const newest = useQuery<NewestThread[]>({
    queryKey: [forumsQueryKey, 'newest', language, userId],
    queryFn: async () => fetchNewestThreads(await requireClient(), language),
  });
  return { threads: newest.data ?? null, loadFailed: newest.isError };
}
