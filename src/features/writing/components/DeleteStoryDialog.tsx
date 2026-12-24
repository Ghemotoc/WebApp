/**
 * DeleteStoryDialog: "Delete <title>?", as board D12 draws it (BOOKS D12, user story 5.12): a
 * dialog in the middle of the screen (a sheet from the bottom on phones) that says what goes,
 * for how long Undo can bring it back, and asks for the title to be typed before it deletes.
 *
 * What it shows: the title as the heading with Close ×; a body line ("The story is hidden at
 * once and waits 30 days in Recently deleted, with Undo. After that it is deleted for good."), with
 * what a class and a contest lose (S1-E16-20; always said, because this page doesn't know either);
 * a meta line naming what goes with it ("3 published chapters, 1 draft and their comments and
 * notes go with it."); "Type the title to delete it"; then "Keep the story" (the main button)
 * and "Delete the story" (the red outline with a bin) on the left, in the board's order.
 * Rules: the story is hidden at once and purged after 30 days (S1-E3-05, content_purge_days);
 * the button stays pressable and, pressed before the title matches, says so beside the field
 * (design books item 9, useMissingField).
 * Who shows it: DeleteStoryControl. What it calls: Sheet, TextInput, useMissingField; the delete
 * itself is the caller's (useStoryActions → delete_my_story()).
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { Notice } from '@/components/ui/Notice';
import { Sheet } from '@/components/ui/Sheet';
import { TextInput } from '@/components/ui/TextInput';
import { useMissingField } from '@/lib/forms/useMissingField';

import type { MyStory } from '../api/stories';
import { languageAttributes } from '@/lib/text-direction';

/** What the dialog needs. */
export interface DeleteStoryDialogProps {
  story: MyStory;
  isOpen: boolean;
  /** True while the delete is on its way; the button waits. */
  isDeleting: boolean;
  /** True when the last delete failed, so the dialog says so. */
  hasFailed: boolean;
  onClose: () => void;
  onDelete: () => void;
}

/** The id of the title field, so a press before the title matches can move the focus there. */
const titleFieldId = 'delete-story-title';

/**
 * Whether what was typed is the title: spaces at the ends and capitals don't count, so a writer
 * who types "stația meteo " for "Stația meteo" can still delete it.
 *
 * @returns true when they match
 */
function typedTitleMatches(typed: string, title: string): boolean {
  return typed.trim().toLocaleLowerCase() === title.trim().toLocaleLowerCase();
}

/**
 * The meta line under the body: what goes with the story, counted from its live chapters
 * (published ones, then drafts and scheduled ones together), joined the reader's own way
 * ("3 published chapters, 1 draft and their comments and notes go with it").
 *
 * @returns the line in the interface language
 */
function useWhatGoesLine(story: MyStory): string {
  const { t, i18n } = useTranslation('writing');
  // Step 1: count the published chapters and the rest (drafts and scheduled chapters).
  const published = story.chapters.filter((chapter) => chapter.status === 'published').length;
  const unpublished = story.chapters.length - published;
  // Step 2: name each count that isn't zero.
  const parts: string[] = [];
  if (published > 0) parts.push(t('deleteStory.goesPublished', { count: published }));
  if (unpublished > 0) parts.push(t('deleteStory.goesDrafts', { count: unpublished }));
  if (parts.length === 0) return t('deleteStory.goesNothing');
  // Step 3: join them as "a, b and c" (en-GB has no comma before "and").
  parts.push(t('deleteStory.goesComments'));
  const listLocale = i18n.language === 'en' ? 'en-GB' : i18n.language;
  const list = new Intl.ListFormat(listLocale, { type: 'conjunction' }).format(parts);
  return t('deleteStory.goesWith', { list });
}

/**
 * Renders the dialog.
 *
 * @returns the sheet, or nothing while it is closed
 */
export function DeleteStoryDialog(props: DeleteStoryDialogProps) {
  const { story, isOpen, isDeleting, hasFailed, onClose, onDelete } = props;
  const { t } = useTranslation('writing');
  const [typed, setTyped] = useState('');
  const missing = useMissingField(!typedTitleMatches(typed, story.title), titleFieldId);
  const whatGoes = useWhatGoesLine(story);
  return (
    <Sheet
      isOpen={isOpen}
      onClose={onClose}
      placement="centre"
      title={t('deleteStory.dialogTitle', { title: story.title })}
    >
      <div className="flex flex-col gap-4">
        <p className="m-0 type-body text-ink">
          {t('deleteStory.dialogBody')} {t('deleteStory.dialogAlso')}
        </p>
        <p className="m-0 type-meta text-ink-muted">{whatGoes}</p>
        <TextInput
          id={titleFieldId}
          label={t('deleteStory.typeTitle')}
          errorMessage={missing.isShown ? t('deleteStory.titleMismatch') : undefined}
          value={typed}
          autoComplete="off"
          {...languageAttributes(story.languageCode)}
          onChange={(event) => setTyped(event.target.value)}
        />
        {hasFailed && <Notice tone="error">{t('deleteStory.failed')}</Notice>}
        <ButtonRow>
          <Button variant="primary" onClick={onClose}>
            {t('deleteStory.keep')}
          </Button>
          <Button
            variant="destructive"
            disabled={isDeleting}
            onClick={() => {
              // Step 1: the title must match first; otherwise say so beside the field.
              if (!missing.isReadyToSend()) return;
              // Step 2: hand the delete to the caller, which hides the story at once.
              onDelete();
            }}
          >
            <ActionIcon name="bin" size={20} />
            {t('deleteStory.confirm')}
          </Button>
        </ButtonRow>
      </div>
    </Sheet>
  );
}
