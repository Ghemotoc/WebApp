/**
 * BookshelfPlaces: the pieces a bookshelf's places are drawn with (bundle CALM-4; redrawn for the
 * website new look in NEWLOOK-6): one book (its cover as a link to the story, BookshelfBook) and
 * the 2 px reading thread under it (ReadingThread). The band's last place is AddStoryPlace.
 * Each book is one link named by every word drawn on its cover: the title and the writer
 * (canvas V92). Nothing is written under the cover but the reading thread.
 * Who uses it: BookshelfBand (the Library's coloured bands) and BookshelfBooks (a bookshelf's own
 * page). What it calls: DrawnCover and StoryCoverArt for uploaded covers.
 */
import { Link } from 'react-router';

import { DrawnCover } from '@/components/covers/DrawnCover';
import { StoryCoverArt } from '@/features/pictures/components/StoryCoverArt';

import type { DrawnCoverChoice } from '@/components/covers/coverDesigns';
import type { ListedStory } from '@/features/discovery/api/storyLists';
import { coverWriterName } from '@/lib/coverWriterName';

import type { CardPlace } from '../api/library';
import { useLibraryTranslation } from '../registerLibraryTranslations';

/**
 * The 2 px reading thread under a story in progress (kit .thr1): how far through it the reader
 * is, by chapters. Its words are in the card's text, so the line is decoration. Drawn in the
 * Library's bands (BookshelfBand) and on a bookshelf's page (BookshelfBooks).
 *
 * @param props.place - the reader's place in the story, or undefined when not started
 * @returns the line, or nothing for a story not started
 */
export function ReadingThread({ place }: { place: CardPlace | undefined }) {
  if (place === undefined || place.total === 0) return null;
  const percent = Math.min(100, Math.round((place.number / place.total) * 100));
  return (
    <span aria-hidden="true" className="mt-1 block h-0.5 overflow-hidden rounded-full bg-ink/20">
      <span className="block h-full bg-ink" style={{ width: `${String(percent)}%` }} />
    </span>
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
    <DrawnCover
      title={story.title}
      penName={coverWriterName(story.writer)}
      choice={cover}
      size="tile"
      isDecorative
      className="w-full"
    />
  );
  // The cover draws the title and the pen name (canvas V92); the link's name says both, so a
  // voice user can say the title they see and a screen reader hears who wrote it (WCAG 2.5.3).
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
