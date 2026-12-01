/**
 * useGuides: the live writing guides, their areas and their authors, for the visitor's country and
 * language (story GUIDES-2).
 *
 * Who calls it: every Guides page (GuidesHomePage, GuideAreaPage, GuidePage, GuideAuthorPage).
 * What it calls: useWebsiteContent for the three guide kinds (the database's website_content(),
 * which picks the address's language before English, LOCALISE-2, and leaves out a guide's review
 * date), then arrangeGuides for the pages' order. The three reads share the website's cache, so
 * moving between Guides pages reads nothing again within the minute.
 */
import { useWebsiteContent } from '@/features/website/hooks/useWebsiteContent';
import {
  guideAreaContentSchema,
  guideAuthorContentSchema,
  guideContentSchema,
} from '@/schemas/guides';

import { arrangeGuides, type ArrangedGuides } from '../lib/arrangeGuides';

/** What the pages get: the arranged lists and how the reads went. */
export interface GuidesState extends ArrangedGuides {
  /** True once all three reads answered (or fell back to a saved copy). */
  isLoaded: boolean;
  /** True when any read failed with no saved copy to show. */
  readFailed: boolean;
}

/**
 * Reads and arranges the guides.
 *
 * @returns the areas, the home entry, the guides, the authors, isLoaded and readFailed
 */
export function useGuides(): GuidesState {
  // Step 1: the three kinds, each parsed with its schema (src/schemas/guides.ts).
  const guides = useWebsiteContent('guide', guideContentSchema);
  const areas = useWebsiteContent('guide_area', guideAreaContentSchema);
  const authors = useWebsiteContent('guide_author', guideAuthorContentSchema);
  // Step 2: the pages' order.
  const arranged = arrangeGuides({
    guides: guides.entries,
    areas: areas.entries,
    authors: authors.entries,
  });
  return {
    ...arranged,
    isLoaded: guides.isLoaded && areas.isLoaded && authors.isLoaded,
    readFailed: guides.readFailed || areas.readFailed || authors.readFailed,
  };
}
