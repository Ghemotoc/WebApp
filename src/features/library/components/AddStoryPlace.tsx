/**
 * AddStoryPlace: the one "Add a story" place at the end of a bookshelf, a dashed 2:3 box that leads
 * to Read (boards C01, C02 and C07, kit `.empty-slot`; NEWLOOK-6, redrawn in V86). Since V86
 * (Robert, 12 Dec 2026) a bookshelf has no fixed number of places, so it ends with this one place
 * instead of ten Empty ones. Its name says which bookshelf it would fill ("Add a story to Keepers").
 * Who uses it: BookshelfBand (the Library's bands) and BookshelfBooks (a bookshelf's own page).
 * What it calls: nothing; the link opens Discover.
 */
import { Link } from 'react-router';

import { useLibraryTranslation } from '../registerLibraryTranslations';

/**
 * The covers' grid on a band: 5 a line until 1024 px, then 10 on one line (kit .shelf10; the
 * kit's 18 px padding and 14 px gap take the nearest steps, 20 and 16 px, docs/board-fixes.md).
 * Also used by a profile's public bookshelves (PublicBookshelfBand).
 */
export const bookshelfPlacesGrid =
  'm-0 grid list-none grid-cols-5 items-start gap-4 rounded-card p-5 min-[1024px]:grid-cols-10';

/**
 * Renders the place.
 *
 * @param props.shelfName - the bookshelf's name, for the link's name
 * @returns the link
 */
export function AddStoryPlace({ shelfName }: { shelfName: string }) {
  const { t } = useLibraryTranslation();
  // The name starts with the visible words, so a voice user can say "Add a story" (WCAG 2.5.3).
  return (
    <Link
      to="/discover"
      aria-label={t('lists.addStoryLabel', { name: shelfName })}
      className="flex aspect-[2/3] w-full items-center justify-center rounded-cover border-2 border-dashed border-ink/35 p-2 text-center type-meta font-semibold text-ink-muted no-underline hover:bg-paper/40"
    >
      {t('lists.addStory')}
    </Link>
  );
}
