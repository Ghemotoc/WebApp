/**
 * StoryTagChips: "Tags" on the story page (S1-E5-01; redrawn to board B01 in NEWLOOK-5a, kit
 * `.tagrow .tag`): each tag as a 32 px box in the box fill, "#mystery", a link to the page of
 * stories with that tag.
 * Who shows it: StoryPage, first in the row under the columns. What it calls: useTagCatalogue for
 * the tag's name in the interface language (CMS-1e); the link keeps the stored name, which the
 * tag page finds in any language.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { listAddress, plainList } from '@/features/discovery/lib/listAddresses';
import { useTagCatalogue } from '@/features/tags/hooks/useTagCatalogue';

/**
 * Renders the section.
 *
 * @param props.tags - the story's tags, as the writer typed them
 * @returns the section, or nothing when the story has no tags
 */
export function StoryTagChips({ tags }: { tags: string[] }) {
  const { t } = useTranslation('reading');
  const { showTag } = useTagCatalogue();
  if (tags.length === 0) return null;
  return (
    <section aria-labelledby="story-tags-heading" className="grid content-start gap-4">
      <h2 id="story-tags-heading" className="m-0 type-heading text-ink-heading">
        {t('storyPage.tags')}
      </h2>
      <ul aria-label={t('storyPage.tags')} className="m-0 flex list-none flex-wrap gap-2 p-0">
        {tags.map((tag) => (
          <li key={tag}>
            <Link
              to={listAddress(plainList('tag', tag))}
              className="inline-flex h-8 items-center rounded-field bg-surface px-3 type-meta font-semibold whitespace-nowrap text-ink no-underline hover:underline"
            >
              {t('storyPage.tagLink', { tag: showTag(tag) })}
            </Link>
          </li>
        ))}
      </ul>
    </section>
  );
}
