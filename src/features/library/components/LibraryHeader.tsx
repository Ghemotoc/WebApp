/**
 * LibraryHeader: the top of the Library (boards C01 and C08 of the website new look, approved by
 * Robert on 4 Dec 2026, 19:39 UTC, kit `.libhead`; NEWLOOK-6).
 *
 * As drawn: "Library" in the 72 px display type with the four tabs beside it on the left, and on
 * the right, in the meta type, how many bookshelves the free plan keeps ("3 shelves of 10, free",
 * or "1 of 3 shelves of 10, free" while there is room). The board's second line, "Private until
 * 18", is the reader's own library setting here (LibraryVisibilityLine: who sees it, with
 * Change), because an adult chooses who sees the library (S1-E13-01; docs/board-fixes.md).
 * Under 1024 px the right side drops under the title.
 * Who uses it: LibraryPage. What it calls: LibraryTabs, useReadingLists (how many bookshelves),
 * useBookshelfLimits and LibraryVisibilityLine.
 */
import { LibraryVisibilityLine } from '@/features/privacy/components/LibraryVisibilityLine';

import { useBookshelfLimits } from '../hooks/useBookshelfLimits';
import { useReadingLists } from '../hooks/useReadingLists';
import type { LibraryTab } from '../lib/libraryTabs';
import { useLibraryTranslation } from '../registerLibraryTranslations';

import { LibraryTabs } from './LibraryTabs';

/**
 * "3 shelves of 10, free", or "1 of 3 shelves of 10, free" while there is room for another.
 *
 * @returns the line, or nothing while the bookshelves load
 */
function ShelfLimitsLine() {
  const { t } = useLibraryTranslation();
  const { lists } = useReadingLists();
  const limits = useBookshelfLimits();
  if (lists === null) return null;
  const values = { filled: lists.length, shelves: limits.shelves, books: limits.books };
  const key = lists.length >= limits.shelves ? 'limits.full' : 'limits.some';
  return <p className="m-0 type-meta text-ink-muted">{t(key, values)}</p>;
}

/**
 * Renders the header.
 *
 * @param props.current - the tab open now
 * @param props.isSignedIn - false for a visitor, who sees the title alone
 * @returns the header
 */
export function LibraryHeader({
  current,
  isSignedIn,
}: {
  current: LibraryTab;
  isSignedIn: boolean;
}) {
  const { t } = useLibraryTranslation();
  return (
    <header className="flex flex-wrap items-end justify-between gap-x-8 gap-y-4">
      <div className="flex min-w-0 flex-wrap items-end gap-x-8 gap-y-4">
        <h1 className="m-0 type-title text-ink-heading min-[1024px]:type-display-1">
          {t('title')}
        </h1>
        {isSignedIn && (
          <div className="min-[1024px]:mb-2">
            <LibraryTabs current={current} />
          </div>
        )}
      </div>
      {isSignedIn && (
        <div className="flex flex-col gap-1 min-[1024px]:items-end min-[1024px]:text-right">
          <ShelfLimitsLine />
          <LibraryVisibilityLine />
        </div>
      )}
    </header>
  );
}
