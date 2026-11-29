/**
 * useForumPostingRules: the posting hint and word limit of the forum picked on New thread (F04,
 * board F04-NewThread).
 *
 * Who calls it: NewThreadFields. What it calls: api/forumPostingRules.ts → forum_posting_rules(),
 * which anyone may read. While it loads, or when it can't be read, the page shows no hint; the
 * database still keeps the limit, so nothing is lost.
 */
import { useQuery } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';

import { requireClient } from '@/features/account/hooks/useMyNames';

import {
  fetchForumPostingRules,
  noPostingRules,
  type ForumPostingRules,
} from '../api/forumPostingRules';

import { forumsQueryKey } from './useForumIndex';

/**
 * Reads one forum's posting rules in the interface language.
 *
 * @param forumSlug - the forum's address; empty while none is picked
 * @returns the rules (none while loading, failed or unpicked)
 */
export function useForumPostingRules(forumSlug: string): ForumPostingRules {
  const { i18n } = useTranslation();
  const language = i18n.language;
  const rules = useQuery<ForumPostingRules>({
    queryKey: [forumsQueryKey, 'posting-rules', forumSlug, language],
    queryFn: async () => fetchForumPostingRules(await requireClient(), forumSlug, language),
    // Step 1: no forum picked yet, nothing to read.
    enabled: forumSlug !== '',
  });
  return rules.data ?? noPostingRules;
}
