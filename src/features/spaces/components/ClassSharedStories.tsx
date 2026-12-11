/**
 * ClassSharedStories: "Stories shared with the class" beside a class page's threads (bundle
 * BOOKS-8; board G03-Class, user story 8.3; it replaces the shelf of CLASSES part c).
 *
 * Who shows it: ClassSpaceContent, in the right column, for a viewer who may read the class.
 * What it shows (board G03, NEWLOOK-10): a white box with the line; the heading with "Open the
 * stories" at its right (every one at /spaces/<slug>/stories, board G04), "6 stories. Only the
 * class can read them.", then the three stories updated last as rows of words ("pen name · Class
 * only · 1 chapter" and a chevron). With none shared yet it says so.
 * What it calls: useClassSpaceStories → class_space_stories(); ClassStoryWordRow.
 */
import { Link } from 'react-router';

import { Notice } from '@/components/ui/Notice';

import { useClassSpaceStories } from '../hooks/useClassStories';
import { useSpacesTranslation } from '../registerSpacesTranslations';

import { ClassStoryWordRow } from './ClassStoryWordRow';

/** How many stories the column shows; "Open the stories" lists them all (board G03). */
const storiesShown = 3;

/**
 * Renders the section.
 *
 * @param props.slug - the class's address
 * @returns the heading, the rows and the link to every story
 */
export function ClassSharedStories({ slug }: { slug: string }) {
  const { t } = useSpacesTranslation();
  const read = useClassSpaceStories(slug);
  const stories = read.data ?? [];
  if (read.isError) return <Notice tone="error">{t('classStories.loadFailed')}</Notice>;
  if (!read.isSuccess) return null;
  return (
    <section
      aria-labelledby="class-stories-heading"
      className="flex flex-col gap-2 rounded-card border border-border bg-paper p-6"
    >
      <div className="mb-1 flex flex-wrap items-baseline justify-between gap-x-4 gap-y-1">
        <h2 id="class-stories-heading" className="m-0 type-subheading text-ink-heading">
          {t('classStories.title')}
        </h2>
        {stories.length > 0 && (
          <Link
            to={`/spaces/${slug}/stories`}
            className="type-label font-semibold whitespace-nowrap text-link underline underline-offset-3"
          >
            {t('classPage.openStories')}
          </Link>
        )}
      </div>
      {stories.length === 0 ? (
        <p className="m-0 type-meta text-ink-muted">{t('classStories.empty')}</p>
      ) : (
        <>
          <p className="m-0 type-meta text-ink-muted">
            {t('classPage.storiesCount', { count: stories.length })}
          </p>
          <ul
            className="m-0 flex list-none flex-col border-t border-hairline p-0"
            aria-label={t('classStories.title')}
          >
            {stories.slice(0, storiesShown).map((story) => (
              <ClassStoryWordRow key={story.slug} story={story} />
            ))}
          </ul>
        </>
      )}
    </section>
  );
}
