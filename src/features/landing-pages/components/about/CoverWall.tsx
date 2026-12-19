/**
 * CoverWall: the About us hero's wall of real story covers (ABOUT-3, board v5.8; Robert, 19 Dec
 * 2026, 16:06-16:14 UTC: the decks' cover wall, every cover linked, shuffled on every visit, edge
 * to edge on the lilac band, drifting slowly for ever with a Pause button).
 *
 * Three columns (two on phones), each holding its covers twice: the track moves up by half its
 * height and starts again, so the wall never ends. The second copy is hidden from screen readers
 * and from the keyboard, so each story is one link once. The wall stops on hover and on focus,
 * and the Pause button (its words turn to Play) stops it for good (WCAG 2.2, 2.2.2); with less motion asked for it never
 * moves and the button goes (AboutMotionStyles). In the editor's preview, or while the covers
 * load, plain tinted places hold the wall's shape.
 * Who draws it: CoverWallHero. What it calls: useAboutCoverWall, StoryCoverArt and DrawnCover, as
 * every story card does.
 */
import { useState } from 'react';
import { Link } from 'react-router';

import { AboutIcon } from '@/components/icons/AboutIcon';
import { resolveCoverChoice } from '@/components/covers/automaticCover';
import { DrawnCover } from '@/components/covers/DrawnCover';
import { buttonClassName } from '@/components/ui/buttonStyles';
import type { ListedStory } from '@/features/discovery/api/storyLists';
import { StoryCoverArt } from '@/features/pictures/components/StoryCoverArt';
import { coverWriterName } from '@/lib/coverWriterName';

import { useAboutCoverWall } from '../../hooks/useAboutCoverWall';
import { useLandingPageTranslation } from '../../registerLandingPageTranslations';

/** How many columns the wall has, and how many places each column shows. */
const columnCount = 3;
const placesPerColumn = 6;

/** The tints of the empty places, the card colours of the new look. */
const placeTints = ['bg-card-sky', 'bg-card-pink', 'bg-card-yellow'] as const;

/**
 * Deals the stories into the columns in turn, the first to column 1, the second to column 2…
 *
 * @param stories - the shuffled stories
 * @returns one list per column
 */
function columnsOf(stories: readonly ListedStory[]): ListedStory[][] {
  const columns: ListedStory[][] = Array.from({ length: columnCount }, () => []);
  stories.forEach((story, position) => columns[position % columnCount]?.push(story));
  return columns;
}

/**
 * One cover: a link to the story named "Title by writer", or, as the second copy, the same
 * picture with no link for anyone.
 *
 * @returns the cover
 */
function WallCover({ story, isCopy }: { story: ListedStory; isCopy: boolean }) {
  const { t } = useLandingPageTranslation();
  const picture = (
    <StoryCoverArt
      story={story}
      className="w-full"
      drawn={
        <DrawnCover
          title={story.title}
          penName={coverWriterName(story.writer)}
          choice={resolveCoverChoice(story)}
          size="tile"
          isDecorative
          className="w-full"
        />
      }
    />
  );
  if (isCopy) return <div className="rounded-cover shadow-cover">{picture}</div>;
  return (
    <Link
      to={`/s/${story.slug}`}
      aria-label={t('about.coverName', { title: story.title, writer: story.writer.displayName })}
      className="block rounded-cover shadow-cover"
    >
      {picture}
    </Link>
  );
}

/**
 * One column's covers, then the same covers again for the endless drift.
 *
 * @returns the column
 */
function WallColumn({ stories, columnNumber }: { stories: ListedStory[]; columnNumber: number }) {
  // Phones show two columns (board v5.8), so the third steps aside under 600 px.
  const phoneClass = columnNumber === 2 ? 'max-[599px]:hidden' : '';
  // Without covers (the preview, loading, or an error), tinted places keep the wall's shape.
  if (stories.length === 0) {
    return (
      <div
        className={`about-wall-column flex flex-col gap-3 sm:gap-4 ${phoneClass}`}
        aria-hidden="true"
      >
        {Array.from({ length: placesPerColumn }, (_, place) => (
          <span
            key={place}
            className={`block aspect-[2/3] rounded-cover ${placeTints[(place + columnNumber) % placeTints.length]}`}
          />
        ))}
      </div>
    );
  }
  return (
    <div className={`about-wall-column min-w-0 ${phoneClass}`}>
      <div className="about-wall-track flex flex-col gap-3 pb-3 sm:gap-4 sm:pb-4">
        <ul className="m-0 flex list-none flex-col gap-3 p-0 sm:gap-4">
          {stories.map((story) => (
            <li key={story.id}>
              <WallCover story={story} isCopy={false} />
            </li>
          ))}
        </ul>
        {/* The second copy: the drift's other half, for the eyes only. */}
        <div className="flex flex-col gap-3 sm:gap-4" aria-hidden="true">
          {stories.map((story) => (
            <WallCover key={story.id} story={story} isCopy />
          ))}
        </div>
      </div>
    </div>
  );
}

/** What the wall needs: its name for screen readers and whether it is the editor's preview. */
interface CoverWallProps {
  label: string;
  isPreview: boolean;
}

/**
 * Renders the wall and its Pause button.
 *
 * @returns the navigation region with the covers
 */
export function CoverWall({ label, isPreview }: CoverWallProps) {
  const { t } = useLandingPageTranslation();
  const [isPaused, setIsPaused] = useState(false);
  const covers = useAboutCoverWall(!isPreview);
  const columns = columnsOf(covers.data ?? []);
  const hasCovers = (covers.data ?? []).length > 0;
  return (
    <nav
      aria-label={label}
      data-paused={isPaused}
      className="about-wall relative -mx-6 -mb-6 mt-6 min-h-[380px] overflow-hidden [mask-image:linear-gradient(transparent,#000_56px)] sm:-mx-12 sm:-mb-12 sm:min-h-[440px] lg:-my-16 lg:mr-[-64px] lg:self-stretch lg:ml-0 lg:min-h-[560px] lg:[mask-image:none]"
    >
      <div className="absolute inset-y-0 right-4 left-4 grid grid-cols-2 gap-3 sm:right-6 sm:left-6 sm:grid-cols-3 sm:gap-4 lg:left-0">
        {columns.map((stories, columnNumber) => (
          <WallColumn key={columnNumber} stories={stories} columnNumber={columnNumber} />
        ))}
      </div>
      {hasCovers && (
        <button
          type="button"
          onClick={() => setIsPaused((paused) => !paused)}
          className={buttonClassName(
            { variant: 'secondary', size: 'small' },
            'about-wall-pause absolute right-9 bottom-4 z-10',
          )}
        >
          <AboutIcon name={isPaused ? 'play' : 'pause'} size={20} />
          {isPaused ? t('about.play') : t('about.pause')}
        </button>
      )}
    </nav>
  );
}
