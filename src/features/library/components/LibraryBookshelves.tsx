/**
 * LibraryBookshelves: the top of the Library's Shelves tab, the reader's bookshelves as bands of
 * colour (boards C01, C07 and C08 of the website new look, approved by Robert on 4 Dec 2026, 19:39
 * UTC; NEWLOOK-6, redrawn without plan limits in V86, Robert, 12 Dec 2026).
 *
 * As drawn on C01 and C07: one BookshelfBand per bookshelf, 16 px apart, then "New bookshelf". No
 * plan limit shows anywhere (V86; board E44: every member has Premium until payments exist, and
 * plans are explained only in Settings › Plan, the Plans page and Help).
 * As drawn on C08, for a reader with no bookshelf yet: "No bookshelves yet", "Group stories that
 * belong together. Stories you start show in History.", then "Find a story" (the view's one main
 * button) and "Make a bookshelf". There is no ready-made first bookshelf.
 * Making a bookshelf opens the shared NewReadingListForm under the buttons, and a new bookshelf
 * opens its own page (as before, GAPS-6).
 * Who uses it: LibraryPage (the Shelves tab). What it calls: useReadingLists → my_reading_lists(),
 * useReadingListActions().createList → create_reading_list(), BookshelfBand.
 */
import { useState } from 'react';
import { Link, useNavigate } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { Notice } from '@/components/ui/Notice';

import type { CardPlace } from '../api/library';
import { useReadingListActions, useReadingLists } from '../hooks/useReadingLists';
import { readingListAddress } from '../lib/readingListAddress';
import { useLibraryTranslation } from '../registerLibraryTranslations';

import { BookshelfBand } from './BookshelfBand';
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

/** "New bookshelf" or "Make a bookshelf": a quiet button with a plus line icon. */
function NewBookshelfButton({ label, onAdd }: { label: string; onAdd: () => void }) {
  return (
    <Button variant="secondary" onClick={onAdd}>
      <ActionIcon name="plus" size={16} />
      {label}
    </Button>
  );
}

/**
 * Board C08: what a reader with no bookshelf sees, the heading, one line and two buttons.
 *
 * @returns the section
 */
function NoBookshelvesYet() {
  const { t } = useLibraryTranslation();
  const [isAdding, setIsAdding] = useState(false);
  return (
    <section aria-labelledby="library-start-heading" className="flex flex-col gap-4">
      <div className="flex flex-wrap items-end justify-between gap-6">
        <div className="flex max-w-[62ch] min-w-0 flex-col gap-2">
          <h2 id="library-start-heading" className="m-0 type-heading text-ink-heading">
            {t('start.heading')}
          </h2>
          <p className="m-0 type-body">{t('start.body')}</p>
        </div>
        {/* The main button first, then the quiet one (ButtonRow, design books item 8). */}
        <ButtonRow>
          <Link
            to="/discover"
            className="inline-flex h-11 items-center rounded-field button-main px-4 type-body font-semibold no-underline"
          >
            {t('start.findStory')}
          </Link>
          {!isAdding && (
            <NewBookshelfButton label={t('start.makeBookshelf')} onAdd={() => setIsAdding(true)} />
          )}
        </ButtonRow>
      </div>
      {isAdding && <NewBookshelfForm onCancel={() => setIsAdding(false)} />}
    </section>
  );
}

/** "New bookshelf" under the bands (board C07), with its name form once pressed. */
function NewBookshelfLine() {
  const { t } = useLibraryTranslation();
  const [isAdding, setIsAdding] = useState(false);
  return (
    <div className="flex flex-col gap-4">
      {!isAdding && (
        <div>
          <NewBookshelfButton label={t('lists.new.button')} onAdd={() => setIsAdding(true)} />
        </div>
      )}
      {isAdding && <NewBookshelfForm onCancel={() => setIsAdding(false)} />}
    </div>
  );
}

/**
 * Renders the bookshelves, the start of a library without one, or nothing while they load.
 *
 * @param props.readingPlaces - the reader's place in each story, by address (my_library())
 * @returns the bands and "New bookshelf" under them
 */
export function LibraryBookshelves({
  readingPlaces,
}: {
  readingPlaces: Record<string, CardPlace>;
}) {
  const { t } = useLibraryTranslation();
  const { lists, loadFailed } = useReadingLists();
  if (loadFailed) return <Notice tone="error">{t('lists.loadFailed')}</Notice>;
  if (lists === null) return null;
  if (lists.length === 0) return <NoBookshelvesYet />;
  return (
    <div className="flex flex-col gap-4">
      {lists.map((list, index) => (
        <BookshelfBand key={list.id} list={list} index={index} readingPlaces={readingPlaces} />
      ))}
      <NewBookshelfLine />
    </div>
  );
}
