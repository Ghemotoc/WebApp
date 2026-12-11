/**
 * useSectionName: a Story Atlas section's name for one story, in the words its category gives it
 * (NEWLOOK-8a-2, board E38): Story world is "Notes" for poetry and non-fiction, Storyline is
 * "Order of poems" for poetry and "Outline" for non-fiction.
 * Who uses it: AtlasSectionNav, BiblePage and StorylinePage. What it calls:
 * useAtlasSectionCounts (which carries the category) and lib/planAreas.ts.
 */
import type { AtlasSection } from '../lib/atlasSections';
import { sectionNameKey } from '../lib/planAreas';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { useAtlasSectionCounts } from './useAtlasSectionCounts';

/**
 * Names a section for the story open now.
 *
 * @param slug - the story's address
 * @returns a function from a section to its name (the default name while the category loads)
 */
export function useSectionName(slug: string): (section: AtlasSection) => string {
  const { t } = useAtlasTranslation();
  const counts = useAtlasSectionCounts(slug);
  return (section) => t(sectionNameKey(section, counts?.categorySlug));
}

/**
 * Says whether the story open now is a book of poems, whose acts are called parts (board E38).
 *
 * @param slug - the story's address
 * @returns true for a book of poems; false for any other category, or while the category loads
 */
export function useIsPoetryBook(slug: string): boolean {
  const counts = useAtlasSectionCounts(slug);
  return counts?.categorySlug === 'poetry';
}
