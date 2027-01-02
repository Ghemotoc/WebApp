/**
 * StoryMoreLinks: "More like this" on the story page (MORELINKS-1; Robert, 17 Dec 2026,
 * proposal 4 of the genres and tags doc): links to the saved-search pages the story's own form,
 * genre and moods make, named the way people search ("Sad poems and verse", "Sad romance stories
 * and novels"; in Romanian "Poezii și versuri: Trist").
 *
 * Why: readers who liked a sad poem find more, and search engines reach every list a story
 * belongs to from the story itself. Since S1-E20-13 (board R8-StoryPage) each page is a row with
 * an arrow, the shared Row (LinkRows), so nobody takes it for one more tag.
 * Who shows it: StoryMainColumn, under Tags. What it calls: useStoryListLinks for
 * the pages (only listed ones), useSavedSearchLinkNames for their names and savedSearchPath for
 * the one address of each. Nothing shows while loading or when the story has no such page.
 */
import { useTranslation } from 'react-i18next';

import { LinkRows } from '@/components/ui/LinkRows';
import { useSavedSearchLinkNames } from '@/features/discovery/hooks/useSavedSearchPage';
import { savedSearchPath } from '@/lib/savedSearch';

import { useStoryListLinks } from '../hooks/useStoryListLinks';

/**
 * Renders the section.
 *
 * @param props.storySlug - the story's address
 * @returns the section, or nothing when there is no page to link
 */
export function StoryMoreLinks({ storySlug }: { storySlug: string }) {
  const { t } = useTranslation('reading');
  const links = useStoryListLinks(storySlug);
  const names = useSavedSearchLinkNames(links);
  // A page without an address, or whose name has not loaded yet, has no row.
  const rows = links.flatMap((parts, index) => {
    const to = savedSearchPath(parts);
    const label = names[index] ?? '';
    return to === null || label === '' ? [] : [{ to, label }];
  });
  if (rows.length === 0) return null;
  return (
    <section aria-labelledby="story-more-heading" className="grid content-start gap-2">
      <h2 id="story-more-heading" className="m-0 type-heading text-ink-heading">
        {t('storyPage.moreLikeThis')}
      </h2>
      <LinkRows rows={rows} />
    </section>
  );
}
