/**
 * BookshelfBand: one of the reader's bookshelves on the Library's Shelves tab, drawn as a band of
 * colour holding its ten places (board C01, kit `.bshelf`, `.shelf10`; NEWLOOK-6).
 *
 * As drawn: the name (a link to the bookshelf's page) in the heading type, "6 of 10" in the meta
 * type, and "Rename shelf" on the right, which opens the bookshelf's page with its name field.
 * Under it the band: lilac, sky and yellow in turn (Robert, 4 Dec 2026, 13:37 UTC: these
 * colours), 20 px inside, with the books face-out, a 2 px reading thread under a story in progress
 * (approved idea 1; no dots on covers), and the free places dashed, each saying Empty and leading
 * to Read. All ten sit on one line from 1024 px, two lines of five below that.
 * Who uses it: LibraryBookshelves. What it calls: BookshelfBook for each cover, designsForRow so
 * neighbours never share a design, and the reader's places (my_library()) for the threads.
 */
import { Link } from 'react-router';

import { designsForRow, resolveCoverChoice } from '@/components/covers/automaticCover';
import { cn } from '@/lib/utils';

import type { CardPlace } from '../api/library';
import type { ReadingList } from '../api/readingLists';
import { readingListAddress } from '../lib/readingListAddress';
import { useLibraryTranslation } from '../registerLibraryTranslations';

import { BookshelfBook } from './BookshelfPlaces';
import { EmptyPlace, bookshelfPlacesGrid } from './EmptyPlace';

/** The bands' colours, in turn (kit .sh-lilac, .sh-sky, .sh-yellow). */
const bandColours = ['bg-card-lilac', 'bg-card-sky', 'bg-card-yellow'] as const;

/** What one band needs. */
export interface BookshelfBandProps {
  list: ReadingList;
  /** How many books one bookshelf holds (reading_list_stories_max). */
  places: number;
  /** The band's position on the page, for its colour. */
  index: number;
  /** The reader's place in each story, by address, for the reading threads. */
  readingPlaces: Record<string, CardPlace>;
}

/**
 * The 2 px reading thread under a story in progress (kit .thr1): how far through it the reader
 * is, by chapters. Its words are in the cover link's name, so the line is decoration.
 *
 * @returns the line, or nothing for a story not started
 */
function ReadingThread({ place }: { place: CardPlace | undefined }) {
  if (place === undefined || place.total === 0) return null;
  const percent = Math.min(100, Math.round((place.number / place.total) * 100));
  return (
    <span aria-hidden="true" className="mt-1 block h-0.5 overflow-hidden rounded-full bg-ink/20">
      <span className="block h-full bg-ink" style={{ width: `${String(percent)}%` }} />
    </span>
  );
}

/**
 * The heading row (kit .bhead): the name, how full it is and Rename shelf.
 *
 * @returns the row
 */
function BandHeading({ list, places }: { list: ReadingList; places: number }) {
  const { t } = useLibraryTranslation();
  const headingId = `bookshelf-${list.id}`;
  return (
    <div className="flex flex-wrap items-baseline gap-x-3 gap-y-1">
      <h2 id={headingId} className="m-0 type-heading min-w-0 break-words">
        <Link
          to={readingListAddress(list.id)}
          className="text-ink-heading no-underline hover:underline"
        >
          {list.name}
        </Link>
      </h2>
      <span className="type-meta text-ink-muted">
        {t('lists.filled', { filled: list.storyCount, count: places })}
      </span>
      <Link
        to={`${readingListAddress(list.id)}#rename`}
        aria-label={t('lists.renameLabel', { name: list.name })}
        className="ml-auto type-meta font-semibold text-link no-underline hover:underline"
      >
        {t('lists.rename')}
      </Link>
    </div>
  );
}

/**
 * Renders one bookshelf.
 *
 * @returns the section
 */
export function BookshelfBand({ list, places, index, readingPlaces }: BookshelfBandProps) {
  // Step 1: the books, as many as one bookshelf holds; neighbours never share a design.
  const books = list.covers.slice(0, places);
  const covers = designsForRow(books);
  const emptyCount = Math.max(0, places - books.length);
  return (
    <section aria-labelledby={`bookshelf-${list.id}`} className="flex flex-col gap-3">
      <BandHeading list={list} places={places} />
      <ul className={cn(bookshelfPlacesGrid, bandColours[index % bandColours.length])}>
        {books.map((story, position) => (
          <li key={story.slug} className="min-w-0">
            <BookshelfBook story={story} cover={covers[position] ?? resolveCoverChoice(story)} />
            <ReadingThread place={readingPlaces[story.slug]} />
          </li>
        ))}
        {/* Step 2: the free places, each a dashed Empty that leads to Read. */}
        {Array.from({ length: emptyCount }, (_, position) => (
          <li key={`empty-${String(position)}`} className="min-w-0">
            <EmptyPlace shelfName={list.name} />
          </li>
        ))}
      </ul>
    </section>
  );
}
