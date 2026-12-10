/**
 * useStoryKindName: a story's kind in one word, its first genre or else its category ("Mystery",
 * "Poetry"), as the Story Atlas boards name it in a meta line ("Drafting · Mystery"; boards E20
 * and E21, NEWLOOK-8a).
 *
 * Who calls it: PlanCard (the Atlas home) and StorySummary (At a glance's hero). What it calls:
 * useGenres for the genres' names, and the writing locale for the category's.
 */
import { useTranslation } from 'react-i18next';

import { genreName } from '@/features/writing/api/genres';
import type { MyStory } from '@/features/writing/api/stories';
import { useGenres } from '@/features/writing/hooks/useGenres';

/**
 * Names the story's kind.
 *
 * @param story - the story, from the writer's own list
 * @returns the first genre's name in the interface language, or the category's
 */
export function useStoryKindName(story: Pick<MyStory, 'genreSlugs' | 'categorySlug'>): string {
  const { i18n } = useTranslation();
  const { t: tWriting } = useTranslation('writing');
  const { genres } = useGenres();
  const firstGenre = genres.find((genre) => genre.slug === story.genreSlugs[0]);
  if (firstGenre !== undefined) return genreName(firstGenre, i18n.language);
  return tWriting(`categories.${story.categorySlug}`, { defaultValue: story.categorySlug });
}
