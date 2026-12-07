/**
 * LibraryShelvesTab: the Library's first tab, Shelves (boards C01 and C08 of the website new look,
 * approved by Robert on 4 Dec 2026, 19:39 UTC; NEWLOOK-6).
 *
 * As drawn on C01, top to bottom: the bookshelves as bands of colour with the line about the free
 * plan (LibraryBookshelves); two boxes side by side, "Only you see this" with the reading goal
 * (ReadingGoalBox) and Reading days (ReadingHabitNote); the page's first wide ad slot; then
 * "Written by you" (MyStoriesShelf). A brand-new library (board C08: nothing read, saved, on a
 * bookshelf or followed) has "Writers to try" beside Only you see this instead of Reading days,
 * and no Written by you.
 * The board's reader level beside the goal waits for its database read (docs/board-fixes.md).
 * Who uses it: LibraryPage. What it calls: the sections above, useRisingWriters for the writers
 * to try and PageAdSlot for the ad.
 */
import { PageAdSlot } from '@/features/ads/components/PageAdSlot';
import { WriterSideBox } from '@/features/discovery/components/WriterSideBox';
import { useRisingWriters } from '@/features/discovery/hooks/useRisingWriters';

import type { LibraryOverview } from '../api/library';
import { useLibraryTranslation } from '../registerLibraryTranslations';

import { LibraryBookshelves } from './LibraryBookshelves';
import { MyStoriesShelf } from './MyStoriesShelf';
import { ReadingGoalBox } from './ReadingGoalBox';
import { ReadingHabitNote } from './ReadingHabitNote';

/** Board C08's right-hand box: three writers to follow. */
function WritersToTry() {
  const { t } = useLibraryTranslation();
  const { writers } = useRisingWriters();
  return <WriterSideBox title={t('start.writersToTry')} writers={writers} />;
}

/**
 * Renders the tab.
 *
 * @param props.overview - the Library's first answer (my_library()), for the reading threads
 * @param props.isNew - true for a library with nothing in it yet (board C08)
 * @returns the tab's sections
 */
export function LibraryShelvesTab({
  overview,
  isNew,
}: {
  overview: LibraryOverview;
  isNew: boolean;
}) {
  return (
    <>
      <LibraryBookshelves readingPlaces={overview.places} />
      {/* Two boxes side by side from 1024 px, each as tall as its own content (kit .g2c.top). */}
      <div className="grid grid-cols-1 items-start gap-5 min-[1024px]:grid-cols-2">
        <ReadingGoalBox />
        {isNew ? <WritersToTry /> : <ReadingHabitNote />}
      </div>
      {/* The page's first ad slot; a library has no single category, so it sends no context. */}
      <PageAdSlot pageKey="library" position={1} />
      {!isNew && <MyStoriesShelf />}
    </>
  );
}
