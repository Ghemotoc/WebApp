/**
 * ReadingListPage: one bookshelf on its own page (bundle GAPS-6; redrawn as board C02 for Robert,
 * 25 Nov 2026, 09:50 UTC: no widget missing between the canvas and the live site).
 *
 * Who shows it: the router, at /library/lists/:listId.
 * What it shows, top to bottom (board C02, NEWLOOK-6): the trail "Library › name"; the name at
 * the display size; a meta line saying how full it is and who sees it ("6 of 10 books · Only
 * you"); for the owner, the row of actions (ReadingListOwnerTools: Find stories, Rename, Delete
 * bookshelf, then who sees it); for anyone else looking at a public bookshelf, whose it is and the
 * Report action (CLAUDE.md rule 6); then the books in their lilac band (BookshelfBooks), and for
 * the owner the line on the books' order and who sees a bookshelf.
 * A private bookshelf, a deleted one, one moderators took away and a mistyped address all show
 * the same "There is no such bookshelf", so nobody learns that a private one exists.
 * What it calls: useReadingList → reading_list(), whose covers leave out what this reader may not
 * see (ratings, blocks, moderation); useBookshelfLimits for the places on a bookshelf;
 * useLibraryOverview → my_library() for the owner's place in each story.
 */
import { Link, useParams } from 'react-router';

import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { Breadcrumb } from '@/components/ui/Breadcrumb';
import { EmptyState } from '@/components/ui/EmptyState';
import { MetaLine } from '@/components/ui/MetaLine';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { brand } from '@/config/brand';
import { ReportButton } from '@/features/reporting/components/ReportButton';

import type { ReadingListDetails } from '../api/readingLists';
import { useBookshelfLimits } from '../hooks/useBookshelfLimits';
import { useLibraryOverview } from '../hooks/useLibraryOverview';
import { useReadingList } from '../hooks/useReadingLists';
import { isReadingListId } from '../lib/readingListAddress';
import { useLibraryTranslation } from '../registerLibraryTranslations';

import { BookshelfBooks } from './BookshelfBooks';
import { ReadingListOwnerTools } from './ReadingListOwnerTools';

/** "There is no such list", with the way back to the Library. */
function UnknownReadingList() {
  const { t } = useLibraryTranslation();
  return (
    <EmptyState
      title={t('lists.page.unknown')}
      description={t('lists.page.unknownBody')}
      action={<Link to="/library">{t('lists.page.backToLibrary')}</Link>}
    />
  );
}

/** "Library › Reading now": the way back, with the bookshelf's name as the current step. */
function ListBreadcrumb({ name }: { name: string }) {
  const { t } = useLibraryTranslation();
  return (
    <div className="type-meta">
      <Breadcrumb
        label={t('lists.page.breadcrumb')}
        steps={[{ label: t('title'), to: '/library' }, { label: name }]}
      />
    </div>
  );
}

/** Whose list it is and the Report action, for a reader looking at someone else's list. */
function OwnerLine({ list }: { list: ReadingListDetails }) {
  const { t } = useLibraryTranslation();
  return (
    <div className="flex flex-wrap items-center gap-4 type-body text-ink-muted">
      <span>
        {t('lists.page.madeBy')}{' '}
        <Link
          to={`/u/${encodeURIComponent(list.ownerHandle)}`}
          className="font-semibold text-link underline underline-offset-2"
        >
          {list.ownerName}
        </Link>
      </span>
      <ReportButton
        itemType="reading_list"
        itemReference={list.id}
        itemLabel={t('lists.page.reportLabel', { name: list.name })}
      />
    </div>
  );
}

/**
 * The meta line above the name: how full the bookshelf is for the owner ("3 of 10 books"), or how
 * many stories it holds for anyone else, then who sees it.
 */
function ListFacts({ list, places }: { list: ReadingListDetails; places: number }) {
  const { t } = useLibraryTranslation();
  const howFull = list.isOwn
    ? t('lists.books', { filled: list.storyCount, count: places })
    : t('lists.count', { count: list.storyCount });
  const seenBy = t(list.isPublic ? 'lists.seenBy.public' : 'lists.seenBy.onlyYou');
  return (
    <div aria-live="polite">
      <MetaLine facts={[{ text: howFull }, { text: seenBy }]} />
    </div>
  );
}

/** The top of the page: breadcrumb, the meta line, the name and, for a visitor, whose it is. */
function ListHeader({ list, places }: { list: ReadingListDetails; places: number }) {
  return (
    <header className="flex flex-col gap-2">
      <ListBreadcrumb name={list.name} />
      <h1 className="m-0 mt-2 type-title break-words text-ink-heading min-[1024px]:type-display-1">
        {list.name}
      </h1>
      <ListFacts list={list} places={places} />
      {!list.isOwn && <OwnerLine list={list} />}
    </header>
  );
}

/** The line under the owner's books (board C02): the order they keep and who sees them. */
function BookshelfNote() {
  const { t } = useLibraryTranslation();
  return <p className="m-0 max-w-none type-meta text-ink-muted">{t('lists.page.orderNote')}</p>;
}

/** The page once the address holds a well-formed ID. */
function KnownAddressPage({ listId }: { listId: string }) {
  const { t } = useLibraryTranslation();
  const { list, loadFailed } = useReadingList(listId);
  const limits = useBookshelfLimits();
  // The owner's own places draw the reading threads and "Chapter 14 of 15" (my_library()).
  const { overview } = useLibraryOverview();
  if (loadFailed) return <Notice tone="error">{t('lists.loadFailed')}</Notice>;
  if (list === undefined) return <PagePlaceholder shape="list" />;
  if (list === null) return <UnknownReadingList />;
  return (
    <>
      <title>
        {t('lists.page.documentTitle', { name: list.name, productName: brand.productName })}
      </title>
      <ListHeader list={list} places={limits.books} />
      {list.isOwn && <ReadingListOwnerTools list={list} />}
      <BookshelfBooks
        list={list}
        places={limits.books}
        readingPlaces={list.isOwn ? (overview?.places ?? {}) : {}}
      />
      {list.isOwn && <BookshelfNote />}
    </>
  );
}

/**
 * Renders the page for the list the address names.
 *
 * @returns the list's page, or "There is no such list"
 */
export function ReadingListPage() {
  const { listId } = useParams();
  return (
    <PageContainer className="tmc-rise flex flex-col gap-8 pt-8 pb-12">
      {isReadingListId(listId) ? (
        <KnownAddressPage key={listId} listId={listId} />
      ) : (
        <UnknownReadingList />
      )}
    </PageContainer>
  );
}
