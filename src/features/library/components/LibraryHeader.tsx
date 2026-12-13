/**
 * LibraryHeader: the top of the Library (boards C01, C07 and C08 of the website new look, approved
 * by Robert on 4 Dec 2026, 19:39 UTC, kit `.libhead`; NEWLOOK-6, V86).
 *
 * As drawn: "Library" in the 72 px display type with the four tabs beside it on the left, and on
 * the right, in the meta type, "Private · Only you see bookshelves". Since V86 (Robert, 12 Dec
 * 2026) the right side shows no plan limit: plans are explained only in Settings › Plan, the Plans
 * page and Help (board E44). The privacy line shows while every bookshelf is private, which is
 * the default; from 18 a member can make one public (docs/board-fixes.md, NEWLOOK-6), and then
 * the line would not be true, so it stays away. Under it, the reader's own library setting
 * (LibraryVisibilityLine: who sees the library, with Change; S1-E13-01).
 * Under 1024 px the right side drops under the title.
 * Who uses it: LibraryPage. What it calls: LibraryTabs, useReadingLists (are the bookshelves
 * private?) and LibraryVisibilityLine.
 */
import { LibraryVisibilityLine } from '@/features/privacy/components/LibraryVisibilityLine';

import { useReadingLists } from '../hooks/useReadingLists';
import type { LibraryTab } from '../lib/libraryTabs';
import { useLibraryTranslation } from '../registerLibraryTranslations';

import { LibraryTabs } from './LibraryTabs';

/**
 * "Private · Only you see bookshelves" (boards C01, C07 and C08), the state first in bold.
 *
 * @returns the line, or nothing while the bookshelves load or when one of them is public
 */
function BookshelvesPrivateLine() {
  const { t } = useLibraryTranslation();
  const { lists } = useReadingLists();
  if (lists === null) return null;
  // A public bookshelf (possible from 18) would make "Only you" untrue.
  if (lists.some((list) => list.isPublic)) return null;
  return (
    <ul className="meta-line">
      <li className="font-semibold text-ink">{t('privateLine.lead')}</li>
      <li>{t('privateLine.body')}</li>
    </ul>
  );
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
          <BookshelvesPrivateLine />
          <LibraryVisibilityLine />
        </div>
      )}
    </header>
  );
}
