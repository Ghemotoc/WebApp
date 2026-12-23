/**
 * ChapterPictureCard: what a writer sees and changes on a picture of a chapter (story S1-E3-09;
 * board 4.3, "Inserted picture"; shared with recipes and how-to guides by S1-E3-14).
 *
 * What it shows: the picture (or a quiet box while it can't be shown) with its check state as a
 * pill in the top-left corner; the alt text field (required, 300 characters, its hint linked);
 * the note on what readers see with the shield icon; "Replace picture" (bundle GAPS-8: a new
 * upload with its own check, in the same place with the same alt text) and "Remove picture".
 * The writer sees their own picture at every stage of its check; readers don't (S1-E10-05).
 * Who uses it: ChapterPictureNodeView (a picture in the text) and LayoutPictureField (a photo of a
 * recipe or guide). Each draws its own frame around it. What it calls: useMyPictureStates (the
 * picture's state and a signed address), PictureReplaceControl and useEditingChapterId (the
 * chapter a new upload belongs to).
 */
import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { InfoPill, type PillTone } from '@/components/ui/InfoPill';
import { TextInput } from '@/components/ui/TextInput';
import type { PictureState, PictureView } from '@/features/pictures/api/pictures';
import { useMyPictureStates } from '@/features/pictures/hooks/useChapterPictures';
import { MAXIMUM_ALT_TEXT_LENGTH } from '@/lib/chapter-pictures';

import { useEditingChapterId } from '../lib/editingChapter';
import { altFieldId } from '../lib/pictureAltField';
import { useEditorTranslation } from '../registerEditorTranslations';

import { PictureReplaceControl } from './PictureReplaceControl';

/** The pill's tone for each state. */
const stateTone: Record<PictureState, PillTone> = {
  checking: 'gold',
  waiting_for_person: 'gold',
  visible: 'sage',
  removed: 'blush',
};

/** The picture with its state pill, or a quiet box while there is nothing to show. */
function PictureWithState(props: {
  view: PictureView | undefined;
  alt: string;
  loadFailed: boolean;
}) {
  const { view, alt, loadFailed } = props;
  const { t } = useEditorTranslation();
  const state = view?.state ?? 'checking';
  return (
    <div className="relative overflow-hidden rounded-card bg-tint">
      {view?.url !== null && view?.url !== undefined && state !== 'removed' ? (
        <img src={view.url} alt={alt} className="block h-auto w-full" />
      ) : (
        <div className="min-h-40" />
      )}
      <span className="absolute top-3 left-3">
        <InfoPill tone={stateTone[state]}>{t(`picture.state.${state}`)}</InfoPill>
      </span>
      {loadFailed && <p className="m-0 p-3 type-body text-destructive">{t('picture.notLoaded')}</p>}
    </div>
  );
}

/** The note under the alt text: what readers see at this stage of the check. */
function PictureStateNote({ state }: { state: PictureState }) {
  const { t } = useEditorTranslation();
  return (
    <div className="flex items-start gap-3 type-body text-ink-heading">
      <ActionIcon name="shield" size={20} className="mt-1 shrink-0" />
      <span>
        <strong className="font-semibold">{t(`picture.noteTitle.${state}`)}</strong>{' '}
        {t(`picture.note.${state}`)}
      </span>
    </div>
  );
}

/** What the card needs. */
export interface ChapterPictureCardProps {
  pictureId: string;
  alt: string;
  onAltChange: (alt: string) => void;
  /** Called with the new picture's ID after "Replace picture". */
  onReplaced: (pictureId: string) => void;
  onRemove: () => void;
  /** The remove button's full name for screen readers, where a page has several pictures. */
  removeLabel?: string;
}

/**
 * Renders the picture, its alt text, its note and its two buttons, without a frame.
 *
 * @returns the parts, one under the other; the caller's frame sets the gap between them
 */
export function ChapterPictureCard(props: ChapterPictureCardProps) {
  const { t } = useEditorTranslation();
  const { pictureId, alt } = props;
  const chapterId = useEditingChapterId();
  const { pictures, loadFailed } = useMyPictureStates([pictureId]);
  const view = pictures[pictureId];
  return (
    <>
      <PictureWithState view={view} alt={alt} loadFailed={loadFailed} />
      <TextInput
        id={altFieldId(pictureId)}
        label={t('picture.altLabel')}
        value={alt}
        maxLength={MAXIMUM_ALT_TEXT_LENGTH}
        required
        onChange={(event) => props.onAltChange(event.target.value)}
        hint={t('picture.altHint')}
        errorMessage={alt.trim() === '' ? t('picture.altMissing') : undefined}
      />
      <PictureStateNote state={view?.state ?? 'checking'} />
      {chapterId !== null && (
        <PictureReplaceControl
          chapterId={chapterId}
          pictureId={pictureId}
          onReplaced={props.onReplaced}
        />
      )}
      <div>
        <Button variant="destructive" aria-label={props.removeLabel} onClick={props.onRemove}>
          {t('picture.remove')}
        </Button>
      </div>
    </>
  );
}
