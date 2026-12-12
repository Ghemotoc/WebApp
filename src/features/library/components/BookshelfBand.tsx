/**
 * BookshelfBand: one of the reader's bookshelves on the Library's Shelves tab, drawn as a band of
 * colour holding its books (board C01, kit `.bshelf`, `.shelf10`; NEWLOOK-6, redrawn in V86).
 *
 * As drawn: the name (a link to the bookshelf's page) in the heading type, "6 stories" in the meta
 * type, and "Rename shelf" on the right, which opens the bookshelf's page with its name field.
 * Under it the band: lilac, sky and yellow in turn (Robert, 4 Dec 2026, 13:37 UTC: these
 * colours), 20 px inside, with the books face-out, a 2 px reading thread under a story in progress
 * (approved idea 1; no dots on covers), and one dashed "Add a story" place at the end that leads
 * to Read. Since V86 (Robert, 12 Dec 2026) a bookshelf shows no plan limit: no "6 of 10" and no
 * row of Empty places. A bookshelf of more than 20 books draws its latest 20 and a View more card
 * to its own page (CLAUDE.md rule 20). Ten a line from 1024 px, five below that.
 * Who uses it: LibraryBookshelves. What it calls: BookshelfBook for each cover, designsForRow so
 * neighbours never share a design, ViewMoreCard, AddStoryPlace and the reader's places
 * (my_library()) for the threads.
 */
import { Link } from 'react-router';

import { designsForRow, resolveCoverChoice } from '@/components/covers/automaticCover';
import { ViewMoreCard } from '@/components/ui/ViewMoreCard';
import { cn } from '@/lib/utils';

import type { CardPlace } from '../api/library';
import type { ReadingList } from '../api/readingLists';
import { bookshelfBandColour } from '../lib/bookshelfBandColours';
import { readingListAddress } from '../lib/readingListAddress';
import { useLibraryTranslation } from '../registerLibraryTranslations';

import { AddStoryPlace, bookshelfPlacesGrid } from './AddStoryPlace';
import { BookshelfBook, ReadingThread } from './BookshelfPlaces';

/** The most covers one band draws (CLAUDE.md rule 20: a shelf of stories shows at most 20). */
const mostCoversOnABand = 20;

/** What one band needs. */
export interface BookshelfBandProps {
  list: ReadingList;
  /** The band's position on the page, for its colour. */
  index: number;
  /** The reader's place in each story, by address, for the reading threads. */
  readingPlaces: Record<string, CardPlace>;
}

/**
 * The heading row (kit .bhead): the name, how many stories it holds and Rename shelf.
 *
 * @returns the row
 */
function BandHeading({ list }: { list: ReadingList }) {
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
      {/* "7 stories", plural-aware (V86: no plan limit beside it). */}
      <span className="type-meta text-ink-muted">
        {t('lists.count', { count: list.storyCount })}
      </span>
      <Link
        to={`${readingListAddress(list.id)}#rename`}
        // The name starts with the visible words, so speech users can say "Rename shelf" (WCAG 2.5.3).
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
export function BookshelfBand({ list, index, readingPlaces }: BookshelfBandProps) {
  // Step 1: the books, at most 20; neighbours never share a design.
  const books = list.covers.slice(0, mostCoversOnABand);
  const covers = designsForRow(books);
  // Step 2: a bookshelf with more books than the band draws ends with View more (rule 20).
  const hasMore = list.storyCount > books.length;
  return (
    <section aria-labelledby={`bookshelf-${list.id}`} className="flex flex-col gap-3">
      <BandHeading list={list} />
      <ul className={cn(bookshelfPlacesGrid, bookshelfBandColour(index))}>
        {books.map((story, position) => (
          <li key={story.slug} className="min-w-0">
            <BookshelfBook story={story} cover={covers[position] ?? resolveCoverChoice(story)} />
            <ReadingThread place={readingPlaces[story.slug]} />
          </li>
        ))}
        {hasMore && (
          <li className="min-w-0">
            <ViewMoreCard
              href={readingListAddress(list.id)}
              shelfTitle={list.name}
              totalCount={list.storyCount}
            />
          </li>
        )}
        {/* Step 3: the one "Add a story" place, which leads to Read (boards C01 and C07). */}
        <li className="min-w-0">
          <AddStoryPlace shelfName={list.name} />
        </li>
      </ul>
    </section>
  );
}
