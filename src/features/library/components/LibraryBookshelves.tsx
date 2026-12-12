/**
 * LibraryBookshelves: the top of the Library's Shelves tab, the reader's bookshelves as bands of
 * colour (boards C01 and C08 of the website new look, approved by Robert on 4 Dec 2026, 19:39
 * UTC; NEWLOOK-6). It replaces the "Bookshelves" card of bundles GAPS-6 and CALM-4.
 *
 * As drawn on C01: one BookshelfBand per bookshelf, 16 px apart, then the meta line "3 of 3
 * bookshelves · free members keep 3 bookshelves of 10 books. …", with "New bookshelf" beside it
 * while the reader has room for another (the limits are public settings, useBookshelfLimits).
 * As drawn on C08, for a reader with no bookshelf yet: "Stories that belong together", the line
 * about the limits, "Find a story" (the view's one main button) and "Make the first bookshelf",
 * over an empty lilac band named "First bookshelf" with its ten Empty places.
 * Making a bookshelf opens the shared NewReadingListForm under the line, and a new bookshelf opens
 * its own page (as before, GAPS-6).
 * Who uses it: LibraryPage (the Shelves tab). What it calls: useReadingLists → my_reading_lists(),
 * useReadingListActions().createList → create_reading_list(), useBookshelfLimits, BookshelfBand.
 */
import { useState } from 'react';
import { Link, useNavigate } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { FactTip } from '@/components/ui/FactTip';
import { Notice } from '@/components/ui/Notice';

import type { CardPlace } from '../api/library';
import { useBookshelfLimits } from '../hooks/useBookshelfLimits';
import { useReadingListActions, useReadingLists } from '../hooks/useReadingLists';
import { readingListAddress } from '../lib/readingListAddress';
import { useLibraryTranslation } from '../registerLibraryTranslations';

import { BookshelfBand } from './BookshelfBand';
import { EmptyBookshelfBand } from './EmptyBookshelfBand';
import { NewReadingListForm } from './NewReadingListForm';

/** The form that names a new bookshelf; a new one opens its own page. */
function NewBookshelfForm({ onCancel }: { onCancel: () => void }) {
  const navigate = useNavigate();
  const { createList } = useReadingListActions();
  return (
    <NewReadingListForm
      idPrefix="library-new-list"
      onCreate={createList}
      onCreated={(listId) => void navigate(readingListAddress(listId))}
      onCancel={onCancel}
    />
  );
}

/** "New bookshelf" (a quiet button with a plus) or "Make the first bookshelf". */
function NewBookshelfButton({ label, onAdd }: { label: string; onAdd: () => void }) {
  return (
    <Button variant="secondary" onClick={onAdd}>
      <ActionIcon name="plus" size={16} />
      {label}
    </Button>
  );
}

/**
 * Board C08: what a reader with no bookshelf sees, the invitation and the empty first band.
 *
 * @returns the section
 */
function FirstBookshelf() {
  const { t } = useLibraryTranslation();
  const limits = useBookshelfLimits();
  const [isAdding, setIsAdding] = useState(false);
  return (
    <section aria-labelledby="library-start-heading" className="flex flex-col gap-4">
      <div className="flex flex-wrap items-end justify-between gap-6">
        <div className="flex max-w-[62ch] min-w-0 flex-col gap-2">
          <h2 id="library-start-heading" className="m-0 type-heading text-ink-heading">
            {t('start.heading')}
          </h2>
          <p className="m-0 type-body">
            {t('start.body', { books: limits.books, shelves: limits.shelves })}
          </p>
        </div>
        <div className="flex flex-wrap gap-3">
          <Link
            to="/discover"
            className="inline-flex h-11 items-center rounded-field button-main px-4 type-body font-semibold no-underline"
          >
            {t('start.findStory')}
          </Link>
          {!isAdding && (
            <NewBookshelfButton label={t('start.makeFirst')} onAdd={() => setIsAdding(true)} />
          )}
        </div>
      </div>
      {isAdding && <NewBookshelfForm onCancel={() => setIsAdding(false)} />}
      <EmptyBookshelfBand name={t('start.firstName')} places={limits.books} />
    </section>
  );
}

/** The line under the bands, with "New bookshelf" while there is room for another. */
function BookshelvesLine({ shelfCount }: { shelfCount: number }) {
  const { t } = useLibraryTranslation();
  const limits = useBookshelfLimits();
  const [isAdding, setIsAdding] = useState(false);
  const hasRoom = shelfCount < limits.shelves;
  return (
    <div className="flex flex-col gap-4">
      <div className="flex flex-wrap items-center gap-x-6 gap-y-3">
        {/* "3 of 3 bookshelves" with the plan and privacy in the i (canvas Version 41, C01). */}
        <FactTip
          className="text-ink-muted"
          fact={t('lists.shelvesCount', { filled: shelfCount, shelves: limits.shelves })}
          text={t('lists.shelvesTip', { shelves: limits.shelves, books: limits.books })}
          buttonLabel={t('lists.shelvesTipLabel')}
        />
        {hasRoom && !isAdding && (
          <NewBookshelfButton label={t('lists.new.button')} onAdd={() => setIsAdding(true)} />
        )}
      </div>
      {isAdding && <NewBookshelfForm onCancel={() => setIsAdding(false)} />}
    </div>
  );
}

/**
 * Renders the bookshelves, the start of a library without one, or nothing while they load.
 *
 * @param props.readingPlaces - the reader's place in each story, by address (my_library())
 * @returns the bands and the line under them
 */
export function LibraryBookshelves({
  readingPlaces,
}: {
  readingPlaces: Record<string, CardPlace>;
}) {
  const { t } = useLibraryTranslation();
  const { lists, loadFailed } = useReadingLists();
  const limits = useBookshelfLimits();
  if (loadFailed) return <Notice tone="error">{t('lists.loadFailed')}</Notice>;
  if (lists === null) return null;
  if (lists.length === 0) return <FirstBookshelf />;
  return (
    <div className="flex flex-col gap-4">
      {lists.map((list, index) => (
        <BookshelfBand
          key={list.id}
          list={list}
          places={limits.books}
          index={index}
          readingPlaces={readingPlaces}
        />
      ))}
      <BookshelvesLine shelfCount={lists.length} />
    </div>
  );
}
