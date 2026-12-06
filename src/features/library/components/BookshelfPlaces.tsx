/**
 * BookshelfPlaces: the pieces a bookshelf's places are drawn with (bundle CALM-4; redrawn for the
 * website new look in NEWLOOK-6): one book (its cover as a link to the story, BookshelfBook), the
 * dashed ghost place and the first ghost's + that links to Read (FindStoriesPlace).
 * Each book is one link named by every word drawn on its cover. Covers this small show the title
 * only (DrawnCover under 100 px), so nothing is cut off.
 * Who uses it: BookshelfBand (the Library's coloured bands) and BookshelfBooks (a bookshelf's own
 * page). What it calls: DrawnCover and StoryCoverArt for uploaded covers.
 */
import { Link } from 'react-router';

import { DrawnCover } from '@/components/covers/DrawnCover';
import { ActionIcon } from '@/components/icons/ActionIcon';
import { StoryCoverArt } from '@/features/pictures/components/StoryCoverArt';

import type { DrawnCoverChoice } from '@/components/covers/coverDesigns';
import type { ListedStory } from '@/features/discovery/api/storyLists';

import { useLibraryTranslation } from '../registerLibraryTranslations';

/** A dashed ghost place, the size and shape of a cover (also used on a bookshelf's page). */
export const ghostClasses =
  'flex aspect-[2/3] w-full items-center justify-center rounded-cover border border-dashed border-dashed-border';

/**
 * The first ghost: a + that links to Read, so an empty place says how to fill it. The bookshelf's
 * own page (BookshelfBooks) uses it too.
 *
 * @param props.name - the bookshelf's name, for the link's name ("Find stories for …")
 * @returns the link
 */
export function FindStoriesPlace({ name }: { name: string }) {
  const { t } = useLibraryTranslation();
  return (
    <Link
      to="/discover"
      aria-label={t('lists.findStories', { name })}
      className={`${ghostClasses} text-ink-muted hover:bg-tint hover:text-ink-heading`}
    >
      <ActionIcon name="plus" size={20} />
    </Link>
  );
}

/**
 * One book on a bookshelf: its cover as a link to the story (also drawn in the Library's coloured
 * bands, BookshelfBand).
 *
 * @param props.story - the story
 * @param props.cover - its drawn cover's design, so neighbours never share one
 * @returns the link
 */
export function BookshelfBook({ story, cover }: { story: ListedStory; cover: DrawnCoverChoice }) {
  const { t } = useLibraryTranslation();
  const drawn = (
    <DrawnCover title={story.title} choice={cover} size="tile" isDecorative className="w-full" />
  );
  // The cover draws the title alone (board C01); the link's name adds the pen name, so a voice
  // user can say the title they see and a screen reader hears who wrote it (WCAG 2.5.3).
  return (
    <Link
      to={`/s/${story.slug}`}
      aria-label={t('lists.coverLink', { title: story.title, penName: story.writer.displayName })}
      className="block"
    >
      <StoryCoverArt story={story} drawn={drawn} className="w-full" />
    </Link>
  );
}
