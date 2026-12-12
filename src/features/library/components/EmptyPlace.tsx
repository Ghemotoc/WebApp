/**
 * EmptyPlace: one free place on a bookshelf band, a dashed 2:3 box saying Empty that leads to Read
 * (boards C01 and C08, kit `.empty-slot`; NEWLOOK-6). Its name says which bookshelf it would fill.
 * Who uses it: BookshelfBand and EmptyBookshelfBand. What it calls: nothing.
 */
import { Link } from 'react-router';

import { useLibraryTranslation } from '../registerLibraryTranslations';

/**
 * The places' grid on a band: 5 a line until 1024 px, then 10 on one line (kit .shelf10; the
 * kit's 18 px padding and 14 px gap take the nearest steps, 20 and 16 px, docs/board-fixes.md).
 */
export const bookshelfPlacesGrid =
  'm-0 grid list-none grid-cols-5 items-start gap-4 rounded-card p-5 min-[1024px]:grid-cols-10';

/**
 * Renders the place.
 *
 * @param props.shelfName - the bookshelf's name, for the link's name
 * @returns the link
 */
export function EmptyPlace({ shelfName }: { shelfName: string }) {
  const { t } = useLibraryTranslation();
  return (
    <Link
      to="/discover"
      aria-label={t('lists.emptyPlace', { name: shelfName })}
      className="flex aspect-[2/3] w-full items-center justify-center rounded-cover border-2 border-dashed border-ink/35 type-meta font-semibold text-ink-muted no-underline hover:bg-paper/40"
    >
      {t('lists.slotEmpty')}
    </Link>
  );
}
