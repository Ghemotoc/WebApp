/**
 * PublicBookshelfBand: one of a person's public bookshelves on their profile's "Lists and
 * bookshelves" tab, drawn as a band of colour holding its books (board C06, kit `.bshelf`,
 * `.shelf10`; NEWLOOK-6).
 *
 * As drawn: the name in the heading type and "7 books" in the meta type, then the band (lilac,
 * sky and yellow in turn, as in the Library) with the books face-out, ten a line from 1024 px.
 * Unlike the owner's own band (BookshelfBand) the free places aren't drawn: nobody can add to
 * someone else's bookshelf (docs/board-fixes.md). The name opens the bookshelf's own page.
 * Who uses it: ProfileBookshelvesPage. What it calls: the Library's BookshelfBook for each cover
 * and designsForRow, so neighbours never share a design.
 */
import { Link } from 'react-router';

import { designsForRow, resolveCoverChoice } from '@/components/covers/automaticCover';
import type { ReadingList } from '@/features/library/api/readingLists';
import { BookshelfBook } from '@/features/library/components/BookshelfPlaces';
import { bookshelfPlacesGrid } from '@/features/library/components/AddStoryPlace';
import { bookshelfBandColour } from '@/features/library/lib/bookshelfBandColours';
import { readingListAddress } from '@/features/library/lib/readingListAddress';
import { hasSome } from '@/lib/publicCounts';
import { cn } from '@/lib/utils';

import { usePeopleTranslation } from '../registerPeopleTranslations';

/** What one band needs. */
export interface PublicBookshelfBandProps {
  list: ReadingList;
  /** How many books one bookshelf holds, so the band draws no more than that. */
  places: number;
  /** The band's position on the page, for its colour. */
  index: number;
}

/**
 * Renders one public bookshelf.
 *
 * @returns the section, named by its heading
 */
export function PublicBookshelfBand({ list, places, index }: PublicBookshelfBandProps) {
  const { t } = usePeopleTranslation();
  const headingId = `public-bookshelf-${list.id}`;
  // Step 1: the books, as many as one bookshelf holds; neighbours never share a design.
  const books = list.covers.slice(0, places);
  const covers = designsForRow(books);
  const colour = bookshelfBandColour(index);
  return (
    <section aria-labelledby={headingId} className="flex flex-col gap-3">
      {/* Step 2: the heading row (kit .bhead): the name, then "7 books". */}
      <div className="flex flex-wrap items-baseline gap-x-3 gap-y-1">
        <h3 id={headingId} className="m-0 min-w-0 type-heading break-words">
          <Link
            to={readingListAddress(list.id)}
            className="text-ink-heading no-underline hover:underline"
          >
            {list.name}
          </Link>
        </h3>
        {/* From the first book on (S1-E20-02). */}
        {hasSome(list.storyCount) && (
          <span className="type-meta text-ink-muted">
            {t('bookshelves.books', { count: list.storyCount })}
          </span>
        )}
      </div>
      {/* Step 3: the band with the books face-out. */}
      <ul className={cn(bookshelfPlacesGrid, colour)}>
        {books.map((story, position) => (
          <li key={story.slug} className="min-w-0">
            <BookshelfBook story={story} cover={covers[position] ?? resolveCoverChoice(story)} />
          </li>
        ))}
      </ul>
    </section>
  );
}
