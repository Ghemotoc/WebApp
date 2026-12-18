/**
 * StoryMoreLinks: "More like this" on the story page (MORELINKS-1; Robert, 17 Dec 2026,
 * proposal 4 of the genres and tags doc): links to the saved-search pages the story's own form,
 * genre and moods make, named the way people search ("Sad poems and verse", "Sad romance stories
 * and novels"; in Romanian "Poezii și versuri: Trist").
 *
 * Why: readers who liked a sad poem find more, and search engines reach every list a story
 * belongs to from the story itself. Each box looks like a tag box (StoryTagChips), so the row
 * reads as one more set of labels.
 * Who shows it: StoryPage, in the left column under Tags. What it calls: useStoryListLinks for
 * the pages (only listed ones), useSavedSearchName for each page's name and savedSearchPath for
 * its one address. Nothing shows while loading or when the story has no such page.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { useSavedSearchName } from '@/features/discovery/hooks/useSavedSearchPage';
import { savedSearchPath, type SavedSearchParts } from '@/lib/savedSearch';

import { useStoryListLinks } from '../hooks/useStoryListLinks';

/**
 * One link: the page's name for search results, to its one address.
 *
 * @param props.parts - the page's filters
 * @returns the list item, or nothing until the names have loaded
 */
function MoreLink({ parts }: { parts: SavedSearchParts }) {
  const name = useSavedSearchName(parts);
  const path = savedSearchPath(parts);
  if (path === null || name === null || name === '') return null;
  return (
    <li>
      <Link
        to={path}
        className="inline-flex min-h-8 items-center rounded-field bg-surface px-3 py-1 type-meta font-semibold text-ink no-underline hover:underline"
      >
        {name}
      </Link>
    </li>
  );
}

/**
 * Renders the section.
 *
 * @param props.storySlug - the story's address
 * @returns the section, or nothing when there is no page to link
 */
export function StoryMoreLinks({ storySlug }: { storySlug: string }) {
  const { t } = useTranslation('reading');
  const links = useStoryListLinks(storySlug);
  if (links.length === 0) return null;
  return (
    <section aria-labelledby="story-more-heading" className="grid content-start gap-4">
      <h2 id="story-more-heading" className="m-0 type-heading text-ink-heading">
        {t('storyPage.moreLikeThis')}
      </h2>
      <ul
        aria-label={t('storyPage.moreLikeThis')}
        className="m-0 flex list-none flex-wrap gap-2 p-0"
      >
        {links.map((parts) => (
          <MoreLink
            key={[parts.categorySlug, parts.genreSlug, parts.moodSlug].join('/')}
            parts={parts}
          />
        ))}
      </ul>
    </section>
  );
}
