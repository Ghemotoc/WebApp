/**
 * LibraryPage: the reader's library, screen 3.7 (story S1-E4-03), drawn to boards C01 and C08 of
 * the website new look (approved by Robert on 4 Dec 2026, 19:39 UTC; NEWLOOK-6).
 *
 * Who shows it: the router, at /library; the top bar's "Library" link leads here.
 * What it shows: the header (LibraryHeader: "Library", the four tabs and the bookshelf limits with
 * who can see the library), then the open tab, kept in the address as ?tab= (lib/libraryTabs.ts):
 *   - Shelves (the board): the bookshelves, Only you see this, Reading days, an ad and Written by
 *     you (LibraryShelvesTab); a brand-new library gets board C08's version.
 *   - Reading lists: the lists the library keeps by itself, Reading, Saved and Finished
 *     (LibraryShelves).
 *   - Following: what the reader follows (FollowingSection), then the page's second ad slot.
 *   - History: Continue reading and Downloaded to read offline.
 * The board draws only Shelves, so what the other three tabs hold is the builder's reading: the
 * sections the Library had before, each under the tab its name points to (docs/board-fixes.md).
 * A signed-out visitor gets a card asking them to log in.
 * What it calls: useLibraryOverview → my_library(), useIsNewLibrary, and the sections above, which
 * make their own reads.
 */
import { Link, useSearchParams } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { PageAdSlot } from '@/features/ads/components/PageAdSlot';
import { useSession } from '@/features/auth/hooks/useSession';

import type { LibraryOverview } from '../api/library';
import { useIsNewLibrary } from '../hooks/useIsNewLibrary';
import { useLibraryOverview } from '../hooks/useLibraryOverview';
import { libraryTabFrom, type LibraryTab } from '../lib/libraryTabs';
import { useLibraryTranslation } from '../registerLibraryTranslations';

import { ContinueReading } from './ContinueReading';
import { FollowingSection } from './FollowingSection';
import { LibraryHeader } from './LibraryHeader';
import { LibraryShelves } from './LibraryShelves';
import { LibraryShelvesTab } from './LibraryShelvesTab';
import { OfflineReadingNote } from './OfflineReadingNote';

/** For a signed-out visitor: what a library does, and the way in. */
function SignedOutLibrary() {
  const { t } = useLibraryTranslation();
  return (
    <div className="flex flex-col items-start gap-3 rounded-card border border-border bg-surface px-8 py-8">
      <h2 className="m-0 type-heading text-ink-heading">{t('signedOut.title')}</h2>
      <p className="m-0 type-body text-ink-muted">{t('signedOut.body')}</p>
      <Link
        to="/sign-in"
        className="inline-flex h-11 items-center rounded-field button-main px-4 type-body font-semibold no-underline"
      >
        {t('signedOut.logIn')}
      </Link>
    </div>
  );
}

/** The History tab: where the reader stopped, then what is saved to read offline. */
function HistoryTab({ overview }: { overview: LibraryOverview }) {
  return (
    <>
      <ContinueReading items={overview.continueReading} />
      <OfflineReadingNote />
    </>
  );
}

/** The Following tab: what the reader follows, then the page's second ad slot. */
function FollowingTab() {
  return (
    <>
      <FollowingSection />
      <PageAdSlot pageKey="library" position={2} />
    </>
  );
}

/**
 * The open tab's sections, once the library has loaded.
 *
 * @param props.tab - the tab open now
 * @returns the sections, a plain error, or nothing while loading
 */
function SignedInLibrary({ tab }: { tab: LibraryTab }) {
  const { t } = useLibraryTranslation();
  const { overview, loadFailed } = useLibraryOverview();
  const isNew = useIsNewLibrary(overview);
  if (loadFailed) return <Notice tone="error">{t('loadFailed')}</Notice>;
  if (overview === null || isNew === null) return null;
  if (tab === 'lists') return <LibraryShelves overview={overview} />;
  if (tab === 'following') return <FollowingTab />;
  if (tab === 'history') return <HistoryTab overview={overview} />;
  return <LibraryShelvesTab overview={overview} isNew={isNew} />;
}

/**
 * Renders the page.
 *
 * @returns the library, or the log-in card
 */
export function LibraryPage() {
  const { t } = useLibraryTranslation();
  const { userId, isKnown } = useSession();
  const [searchParams] = useSearchParams();
  const tab = libraryTabFrom(searchParams.get('tab'));
  const isSignedIn = isKnown && userId !== null;
  return (
    // The board's 28 px gaps take the nearest step, 32 px (docs/board-fixes.md).
    <PageContainer className="tmc-rise flex flex-col gap-8 pt-8 pb-16">
      <title>{t('documentTitle')}</title>
      <LibraryHeader current={tab} isSignedIn={isSignedIn} />
      {isKnown && (userId === null ? <SignedOutLibrary /> : <SignedInLibrary tab={tab} />)}
    </PageContainer>
  );
}
