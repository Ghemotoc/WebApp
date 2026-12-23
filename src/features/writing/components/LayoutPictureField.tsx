/**
 * LayoutPictureField: one photo of a recipe or how-to guide, in the boxes of the chapter editor
 * (S1-E3-14, COOK-4g; Robert, 23 Dec 2026).
 *
 * Without a photo it is one quiet button, "Add picture", which opens the same dialog as a picture
 * in the text: the file and its alt text, then the upload and its check (CLAUDE.md rule 19). With a
 * photo it shows the picture with its check state, its alt text, "Replace picture" and "Remove
 * picture". New photos need the `picture_uploads` switch; one that is there already can still be
 * described, or removed, while the switch is off.
 * Who uses it: LayoutPhotoSection (the photo of the result), RecipeStepsEditor and
 * HowToStepsEditor (a photo of a step). What it calls: useChapterForNewPicture, PictureInsertDialog,
 * ChapterPictureCard and useFocusAfterAdd.
 */
import { useState } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import type { LayoutPicture } from '@/schemas/layoutFields';

import { useChapterForNewPicture } from '../hooks/useChapterForNewPicture';
import { useFocusAfterAdd } from '../hooks/useFocusAfterAdd';
import { altFieldId } from '../lib/pictureAltField';
import { useEditorTranslation } from '../registerEditorTranslations';

import { ChapterPictureCard } from './ChapterPictureCard';
import { PictureInsertDialog } from './PictureInsertDialog';

/** What the field needs. */
export interface LayoutPictureFieldProps {
  /** The field's own id, unique on the page: the "Add picture" button carries it. */
  id: string;
  /** What the photo belongs to, in words ("Step 2"), for screen readers. */
  rowName: string;
  picture: LayoutPicture | null;
  onChange: (picture: LayoutPicture | null) => void;
}

/** "Add picture" and its dialog, which exists only while it is open. */
function AddPicture(props: {
  id: string;
  rowName: string;
  chapterId: string;
  onAdded: (picture: LayoutPicture) => void;
  onCancelled: () => void;
}) {
  const { t } = useEditorTranslation();
  const [isOpen, setOpen] = useState(false);
  /** Closed without a picture, or just before the picture is handed over. */
  function close() {
    setOpen(false);
    props.onCancelled();
  }
  return (
    <div>
      <Button
        id={props.id}
        variant="secondary"
        aria-label={t('layoutPicture.addRow', { row: props.rowName })}
        onClick={() => setOpen(true)}
      >
        <ActionIcon name="picture" aria-hidden="true" />
        {t('layoutPicture.add')}
      </Button>
      {isOpen && (
        <PictureInsertDialog
          chapterId={props.chapterId}
          isOpen
          onClose={close}
          onAdded={({ pictureId, alt }) => props.onAdded({ id: pictureId, alt })}
        />
      )}
    </div>
  );
}

/**
 * Renders the photo, or the button that adds one.
 *
 * @returns the field; nothing while there is no photo and none can be added
 */
export function LayoutPictureField({ id, rowName, picture, onChange }: LayoutPictureFieldProps) {
  const { t } = useEditorTranslation();
  const chapterId = useChapterForNewPicture();
  const focusSoon = useFocusAfterAdd();
  if (picture !== null) {
    return (
      <figure
        aria-label={t('layoutPicture.label', { row: rowName })}
        className="m-0 flex max-w-md flex-col gap-4"
      >
        <ChapterPictureCard
          pictureId={picture.id}
          alt={picture.alt}
          onAltChange={(alt) => onChange({ ...picture, alt })}
          onReplaced={(newId) => onChange({ ...picture, id: newId })}
          onRemove={() => {
            onChange(null);
            focusSoon(id);
          }}
          removeLabel={t('layoutPicture.removeRow', { row: rowName })}
        />
      </figure>
    );
  }
  if (chapterId === null) return null;
  return (
    <AddPicture
      id={id}
      rowName={rowName}
      chapterId={chapterId}
      onAdded={(added) => {
        onChange(added);
        // The alt text is the next thing to check, so the focus goes there (WCAG 2.4.3).
        focusSoon(altFieldId(added.id));
      }}
      onCancelled={() => focusSoon(id)}
    />
  );
}
