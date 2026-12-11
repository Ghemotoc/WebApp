/**
 * ClassStoryWordRow: one story shared with a class as a row of words, for the class page's side
 * box (NEWLOOK-10; board G03-Class, the kit's `ul.words`).
 *
 * Who shows it: ClassSharedStories. The stories page (board G04) keeps covers: ClassStoryRow.
 * What it shows: the title, then "pen name · Class only · 1 chapter" and a chevron, all one link
 * to the story, 56 px tall with a line under it.
 * What it calls: MetaLine and ChevronRightIcon.
 */
import { Link } from 'react-router';

import { ChevronRightIcon } from '@/components/icons/ChevronRightIcon';
import { MetaLine } from '@/components/ui/MetaLine';
import type { ListedStory } from '@/features/discovery/api/storyLists';

import { useSpacesTranslation } from '../registerSpacesTranslations';

/**
 * One story as a row of words.
 *
 * @param props.story - the story
 * @returns the list item
 */
export function ClassStoryWordRow({ story }: { story: ListedStory }) {
  const { t } = useSpacesTranslation();
  return (
    <li className="border-b border-hairline">
      <Link
        to={`/s/${story.slug}`}
        className="flex min-h-14 items-center gap-3 px-1 py-3 text-ink no-underline hover:bg-tint"
      >
        <span className="grid min-w-0 flex-1 gap-0.5">
          <span className="type-body font-semibold break-words text-ink-heading">
            {story.title}
          </span>
          <MetaLine
            facts={[
              { text: story.writer.displayName },
              { text: t('classPage.classOnly'), kind: 'state' },
              { text: t('classPage.chapters', { count: story.chapterCount }) },
            ]}
          />
        </span>
        <span className="shrink-0 text-ink-muted">
          <ChevronRightIcon size={18} />
        </span>
      </Link>
    </li>
  );
}
