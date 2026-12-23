/**
 * ReadingListOwnerTools: the owner's actions on a bookshelf's page, one row under the name as
 * drawn on board C02 (NEWLOOK-6, kit .btn with line icons): "Find stories" (the view's one main
 * button), "Rename" and "Delete bookshelf" as quiet buttons, then who sees it under the row
 * (bundle GAPS-6 built them as a "Manage bookshelf" card; a row since 25 Nov 2026).
 *
 * - Find stories: the raspberry main button with the search icon, to Read, where "Add to a
 *   bookshelf" fills the places.
 * - Rename: opens the name field with Save under the row; the database's refusal (a name already
 *   used, HTML, too long) is said under the field.
 * - Who sees it: a drop-down in the shared style, "Only you" or "Anyone with the link"; it saves
 *   at once. Only members of 18 and over have the choice: under 18 a bookshelf is private
 *   (SHELF-18, 22 Dec 2026), and the database refuses the rest.
 * - Delete bookshelf asks once more (TwoStepDelete), then returns to the Library.
 * Removing a story is under each book (BookshelfBooks).
 * Who uses it: ReadingListPage. What it calls: useReadingListActions → update_reading_list() and
 * delete_reading_list().
 */
import { useState, type FormEvent } from 'react';
import { Link, useLocation, useNavigate } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { Select } from '@/components/ui/Select';
import { TextInput } from '@/components/ui/TextInput';
import { useMyAgeBand } from '@/features/account/hooks/useMyAgeBand';
import { TwoStepDelete } from '@/features/atlas/components/TwoStepDelete';

import {
  readingListFailureKey,
  readingListNameMax,
  type ReadingListDetails,
} from '../api/readingLists';
import { useReadingListActions } from '../hooks/useReadingLists';
import { useLibraryTranslation } from '../registerLibraryTranslations';

/** The name field with Save, shown once "Rename" is pressed. */
function RenameForm({ list }: { list: ReadingListDetails }) {
  const { t } = useLibraryTranslation();
  const { changeList } = useReadingListActions();
  const [name, setName] = useState(list.name);
  const [isSaving, setIsSaving] = useState(false);
  const [errorMessage, setErrorMessage] = useState<string | undefined>(undefined);
  const [isSaved, setIsSaved] = useState(false);

  /** Saves the new name, or says why it can't be used. */
  async function submit(event: FormEvent) {
    event.preventDefault();
    if (isSaving) return;
    setIsSaving(true);
    setIsSaved(false);
    setErrorMessage(undefined);
    try {
      await changeList(list.id, { name });
      setIsSaved(true);
    } catch (error) {
      setErrorMessage(t(readingListFailureKey(error)));
    }
    setIsSaving(false);
  }

  return (
    <form
      id="reading-list-rename"
      onSubmit={(event) => void submit(event)}
      className="flex max-w-xl flex-col gap-3"
    >
      <TextInput
        id="reading-list-name"
        label={t('lists.page.nameLabel')}
        value={name}
        maxLength={readingListNameMax}
        onChange={(event) => setName(event.target.value)}
        errorMessage={errorMessage}
      />
      <div className="flex flex-wrap items-center gap-3">
        <Button type="submit" variant="secondary" isLoading={isSaving}>
          {t('lists.page.saveName')}
        </Button>
        <span aria-live="polite" className="type-body text-ink-muted">
          {isSaved ? t('lists.page.saved') : ''}
        </span>
      </div>
    </form>
  );
}

/** "Who sees it": Only you, or Anyone with the link, with what a public bookshelf shows. */
function AudienceChoice({ list }: { list: ReadingListDetails }) {
  const { t } = useLibraryTranslation();
  const { changeList } = useReadingListActions();
  const [errorMessage, setErrorMessage] = useState<string | null>(null);
  const options = [
    { value: 'private', label: t('lists.seenBy.onlyYou') },
    { value: 'public', label: t('lists.seenBy.public') },
  ];

  /** Saves the choice at once; the drop-down shows the saved value again if it fails. */
  function choose(value: string) {
    setErrorMessage(null);
    changeList(list.id, { isPublic: value === 'public' }).catch((error: unknown) =>
      setErrorMessage(t(readingListFailureKey(error))),
    );
  }

  return (
    <div className="flex flex-col gap-2">
      <Select
        id="reading-list-audience"
        label={t('lists.page.audienceLabel')}
        isLabelVisible
        placement="form"
        options={options}
        value={list.isPublic ? 'public' : 'private'}
        onChange={choose}
        descriptionId="reading-list-audience-hint"
      />
      <p id="reading-list-audience-hint" className="m-0 type-meta text-ink-muted">
        {t('lists.page.audienceHint')}
      </p>
      <div aria-live="polite">
        {errorMessage !== null && <Notice tone="error">{errorMessage}</Notice>}
      </div>
    </div>
  );
}

/**
 * Renders the owner's row of actions, and the name field once Rename is pressed.
 *
 * @param props.list - the reader's own bookshelf
 * @returns the row
 */
export function ReadingListOwnerTools({ list }: { list: ReadingListDetails }) {
  const { t } = useLibraryTranslation();
  const navigate = useNavigate();
  const { deleteList } = useReadingListActions();
  const isAdult = useMyAgeBand() === '18_plus';
  // The Library's "Rename shelf" links here with #rename, so the name field opens at once
  // (board C01, NEWLOOK-6).
  const { hash } = useLocation();
  const [isRenaming, setIsRenaming] = useState(hash === '#rename');

  /** Deletes the bookshelf, then goes back to the Library, where it is gone from the rows. */
  async function deleteThenLeave(): Promise<null> {
    await deleteList(list.id);
    void navigate('/library');
    return null;
  }

  return (
    <div className="flex flex-col gap-4">
      <div className="flex flex-wrap items-start gap-3">
        <Link to="/discover" className={buttonClassName({ variant: 'primary' })}>
          <ActionIcon name="search" size={16} />
          {t('lists.page.discover')}
        </Link>
        <Button
          variant="secondary"
          aria-expanded={isRenaming}
          aria-controls={isRenaming ? 'reading-list-rename' : undefined}
          onClick={() => setIsRenaming((open) => !open)}
        >
          <ActionIcon name="pen" size={16} />
          {t('lists.page.rename')}
        </Button>
        <TwoStepDelete
          buttonLabel={t('lists.page.delete')}
          buttonIcon={<ActionIcon name="bin" size={16} />}
          question={t('lists.page.deleteQuestion', { name: list.name })}
          yesLabel={t('lists.page.deleteYes')}
          keepLabel={t('lists.page.deleteKeep')}
          failedMessage={t('lists.errors.saveFailed')}
          onDelete={deleteThenLeave}
        />
      </div>
      {isRenaming && <RenameForm list={list} />}
      {isAdult && <AudienceChoice list={list} />}
    </div>
  );
}
