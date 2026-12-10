/**
 * AddToReadingList: "Add to a bookshelf" on the story page: the library button opens a panel under
 * it with a row for each of the reader's bookshelves and a way to make a new one with the story
 * already on it (bundle GAPS-6; a sheet in CALM-4; the panel of board C03 since NEWLOOK-6).
 *
 * The rules (board C03; the simplified design's Bookshelves, Robert, 20 Nov 2026):
 *   - One row per bookshelf, split by hairlines: its colour, its name, "4 of 10" and a + (or a
 *     pressed tick, "6 of 10 · this story is on it") that saves at once.
 *   - A full bookshelf says "10 of 10 · Full" with a lock, never in red; the story can still come
 *     off one it is on.
 *   - "New bookshelf" is the last row while the reader has room for one; the limits are written
 *     once, at the bottom.
 * Nothing is read until the panel opens, so the story page loads nothing extra.
 * On the story page the button reads "Add to library" or, pressed, "In library"; the panel's meta
 * line says the story is in History already when it is, and the Library drop-down sits under the
 * limits (bundle 2, board B01; docs/board-fixes.md).
 * Who uses it: StoryReadingActions, for a signed-in reader who isn't the story's writer.
 * What it calls: BookshelfPopover; useStoryListChoices → story_reading_lists();
 * useReadingListActions → set_story_in_reading_list() and create_reading_list();
 * useBookshelfLimits for the limits.
 */
import { useCallback, useId, useRef, useState, type ReactNode } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { NavIcon } from '@/components/icons/NavIcon';
import { Button } from '@/components/ui/Button';
import { FactTip } from '@/components/ui/FactTip';
import { Notice } from '@/components/ui/Notice';

import { readingListFailureKey, type StoryListChoice } from '../api/readingLists';
import { useBookshelfLimits } from '../hooks/useBookshelfLimits';
import { useReadingListActions, useStoryListChoices } from '../hooks/useReadingLists';
import { useLibraryTranslation } from '../registerLibraryTranslations';

import { BookshelfChoiceRow } from './BookshelfChoiceRow';
import { BookshelfPopover } from './BookshelfPopover';
import { NewReadingListForm } from './NewReadingListForm';

/** The rows, "New bookshelf" and the line with the limits. */
function BookshelfRows(props: {
  choices: StoryListChoice[];
  onChange: (listId: string, isIn: boolean) => Promise<void>;
  onNew: () => void;
}) {
  const { t } = useLibraryTranslation();
  const limits = useBookshelfLimits();
  return (
    <>
      <ul aria-label={t('lists.heading')} className="m-0 mt-3 list-none p-0">
        {props.choices.map((choice, index) => (
          <BookshelfChoiceRow
            key={choice.id}
            choice={choice}
            places={limits.books}
            onChange={props.onChange}
            index={index}
          />
        ))}
        {/* "New bookshelf" is the last row while there is room for one (board C03 draws none
            when every bookshelf is used). */}
        {props.choices.length < limits.shelves && (
          <li className="border-t border-hairline py-2">
            <Button variant="text" onClick={props.onNew}>
              <ActionIcon name="plus" size={16} />
              {t('lists.new.button')}
            </Button>
          </li>
        )}
      </ul>
      {props.choices.length === 0 && (
        <p className="m-0 type-body text-ink-muted">{t('lists.add.none')}</p>
      )}
      {/* "3 of 3 bookshelves" with the plan in the i (canvas Version 41, C03). */}
      <FactTip
        className="border-t border-hairline pt-3 text-ink-muted"
        fact={t('lists.shelvesCount', { filled: props.choices.length, shelves: limits.shelves })}
        text={t('lists.add.limitTip', { shelves: limits.shelves, books: limits.books })}
        buttonLabel={t('lists.shelvesTipLabel')}
      />
    </>
  );
}

/** The open panel's content: the rows, or the name form for a new bookshelf. */
function ListChoices({ storySlug }: { storySlug: string }) {
  const { t } = useLibraryTranslation();
  const { choices, loadFailed } = useStoryListChoices(storySlug, true);
  const { setStoryInList, createList } = useReadingListActions();
  const [isNaming, setIsNaming] = useState(false);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);
  if (loadFailed) return <Notice tone="error">{t('lists.loadFailed')}</Notice>;
  if (choices === null) return null;

  /** Puts the story on a bookshelf or takes it off; says why, and rejects, when it can't. */
  async function change(listId: string, isIn: boolean): Promise<void> {
    setErrorMessage(null);
    try {
      await setStoryInList({ listId, storySlug, isIn });
    } catch (error) {
      setErrorMessage(t(readingListFailureKey(error)));
      throw error;
    }
  }

  if (isNaming) {
    return (
      <NewReadingListForm
        idPrefix={`story-new-list-${storySlug}`}
        onCreate={createList}
        onCreated={(listId) => {
          setIsNaming(false);
          // A failure is already said under the rows by change().
          change(listId, true).catch(() => undefined);
        }}
        onCancel={() => setIsNaming(false)}
      />
    );
  }
  return (
    <div className="flex flex-col">
      <BookshelfRows choices={choices} onChange={change} onNew={() => setIsNaming(true)} />
      <div aria-live="polite">
        {errorMessage !== null && <Notice tone="error">{errorMessage}</Notice>}
      </div>
    </div>
  );
}

/** What the control needs. */
export interface AddToReadingListProps {
  storySlug: string;
  /** The button's words; "Add to a bookshelf" when left out. */
  buttonLabel?: string;
  /** True once the story is in the library: the quiet button shows pressed (board B01). */
  isPressed?: boolean;
  /** The meta line under the panel's title ("The story is in History already. …"), or none. */
  subline?: string | null;
  /** Shown under the limits in the panel (the story page's Library drop-down). */
  panelBottom?: ReactNode;
}

/**
 * Renders the button and, once pressed, the panel under it.
 *
 * @param props.storySlug - the story's address
 * @returns the control
 */
export function AddToReadingList({
  storySlug,
  buttonLabel,
  isPressed,
  subline = null,
  panelBottom = null,
}: AddToReadingListProps) {
  const { t } = useLibraryTranslation();
  const [isOpen, setIsOpen] = useState(false);
  const buttonRef = useRef<HTMLButtonElement>(null);
  const panelId = `bookshelves-${useId().replace(/:/g, '')}`;
  // Stable, so the panel's outside-press listener isn't added again on every draw.
  const closePanel = useCallback(() => setIsOpen(false), []);
  return (
    <div className="relative">
      <Button
        ref={buttonRef}
        variant="secondary"
        aria-haspopup="dialog"
        aria-expanded={isOpen}
        aria-controls={isOpen ? panelId : undefined}
        aria-pressed={isPressed}
        onClick={() => setIsOpen((open) => !open)}
      >
        <NavIcon name="library" size={16} />
        {buttonLabel ?? t('lists.add.button')}
      </Button>
      {isOpen && (
        <BookshelfPopover
          id={panelId}
          title={t('lists.add.button')}
          subline={subline}
          openerRef={buttonRef}
          onClose={closePanel}
        >
          <ListChoices storySlug={storySlug} />
          {panelBottom !== null && <div className="mt-4">{panelBottom}</div>}
        </BookshelfPopover>
      )}
    </div>
  );
}
