/**
 * ClassStoryRow: one story shared with a class, as a row (bundle BOOKS-8; boards G03-Class and
 * G04-ClassStories, user stories 8.3 and 8.4).
 *
 * Who shows it: ClassStoriesPage (the class page's side box uses ClassStoryWordRow since
 * NEWLOOK-10).
 * What it shows (NEWLOOK-10, kit .clsrow): a 72 px cover, the title as the link to the story,
 * then the pen name, "Class only" in bold and the number of chapters, with a line under the row.
 * A writer's own story adds "Make public" at the right end (board G04; under the words on
 * phones, so the title keeps its width), outside the link so the two never nest.
 * What it calls: StoryCoverArt and DrawnCover.
 */
import type { ReactNode } from 'react';
import { Link } from 'react-router';

import { DrawnCover } from '@/components/covers/DrawnCover';
import type { DrawnCoverChoice } from '@/components/covers/coverDesigns';
import { MetaLine } from '@/components/ui/MetaLine';
import type { ListedStory } from '@/features/discovery/api/storyLists';
import { StoryCoverArt } from '@/features/pictures/components/StoryCoverArt';

import { useSpacesTranslation } from '../registerSpacesTranslations';

/**
 * One story as a row.
 *
 * @param props.story - the story
 * @param props.cover - its automatic or drawn cover
 * @param props.action - a button beside the link (the writer's "Make public"), if any
 * @returns the list item
 */
export function ClassStoryRow({
  story,
  cover,
  action,
}: {
  story: ListedStory;
  cover: DrawnCoverChoice;
  action?: ReactNode;
}) {
  const { t } = useSpacesTranslation();
  return (
    <li className="grid grid-cols-[72px_minmax(0,1fr)] items-center gap-4 border-b border-hairline px-1 py-4 sm:grid-cols-[72px_minmax(0,1fr)_auto]">
      <StoryCoverArt
        story={story}
        className="w-18"
        drawn={
          <DrawnCover
            title={story.title}
            choice={cover}
            size="tile"
            isDecorative
            className="w-18"
          />
        }
      />
      <span className="grid min-w-0">
        <Link
          to={`/s/${story.slug}`}
          className="type-long font-semibold break-words text-ink-heading no-underline hover:underline"
        >
          {story.title}
        </Link>
        <MetaLine
          facts={[
            { text: story.writer.displayName },
            { text: t('classPage.classOnly'), kind: 'state' },
            { text: t('classPage.chapters', { count: story.chapterCount }) },
          ]}
        />
      </span>
      {action !== undefined && <div className="col-start-2 sm:col-start-auto">{action}</div>}
    </li>
  );
}
