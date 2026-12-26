/**
 * useAuthorWorks: the other works of a classic writer, 20 at a time, of one kind or of every kind
 * (story S1-E5-17).
 *
 * Who calls it: AuthorWorks. What it calls: useStoryList → browse_stories('classic_author'), which
 * applies every reader rule and gives each work once, in the edition for this reader.
 */
import { useStoryList } from '@/features/discovery/hooks/useStoryList';

import type { AuthorPageData, WorkKind } from '../api/authorPage';

/**
 * Follows the list.
 *
 * @param author - the writer's page: its ID and the work already shown under "Start here"
 * @param kind - one kind of work, or null for every kind
 * @returns what useStoryList returns, its stories without the work under "Start here"
 */
export function useAuthorWorks(author: AuthorPageData, kind: WorkKind | null) {
  const list = useStoryList({
    kind: 'classic_author',
    key: kind === null ? author.id : `${author.id}:${kind}`,
    categorySlug: null,
    completion: null,
    languageCode: null,
    sortOrder: null,
  });
  return { ...list, stories: list.stories.filter((story) => story.id !== author.best.id) };
}
