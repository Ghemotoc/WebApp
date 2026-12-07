/**
 * EmptyBookshelfBand: the lilac band of a bookshelf not made yet, "First bookshelf · 0 of 10",
 * with its ten dashed Empty places, each leading to Read (board C08 of the website new look,
 * approved by Robert on 4 Dec 2026, 19:39 UTC; NEWLOOK-6).
 * Who uses it: LibraryBookshelves (a library with no bookshelf). What it calls: EmptyPlace.
 */
import { useId } from 'react';

import { useLibraryTranslation } from '../registerLibraryTranslations';

import { EmptyPlace, bookshelfPlacesGrid } from './EmptyPlace';

/**
 * Renders the band.
 *
 * @param props.name - the band's name ("First bookshelf")
 * @param props.places - how many places a bookshelf holds
 * @returns the section
 */
export function EmptyBookshelfBand({ name, places }: { name: string; places: number }) {
  const { t } = useLibraryTranslation();
  const headingId = useId();
  return (
    <section aria-labelledby={headingId} className="flex flex-col gap-3">
      <div className="flex flex-wrap items-baseline gap-x-3 gap-y-1">
        <h2 id={headingId} className="m-0 type-heading text-ink-heading">
          {name}
        </h2>
        <span className="type-meta text-ink-muted">
          {t('lists.filled', { filled: 0, count: places })}
        </span>
      </div>
      <ul className={`${bookshelfPlacesGrid} bg-card-lilac`}>
        {Array.from({ length: places }, (_, position) => (
          <li key={position} className="min-w-0">
            <EmptyPlace shelfName={name} />
          </li>
        ))}
      </ul>
    </section>
  );
}
