/**
 * ChapterPreviewDialog: "Preview", the chapter as readers will see it (story S1-E3-03; board 4.3,
 * the Preview button in the Publish panel).
 *
 * What it shows: the chapter's title and its text drawn by ChapterText, the reader's renderer,
 * so the writer sees exactly what will be published (the draft as saved on screen now). A native
 * <dialog>: focus stays inside, Escape closes it. Pictures show as readers will see them: a
 * picture still in its check shows "Picture being checked" (S1-E3-09), and a music or video card
 * shows its play button (S1-E3-10).
 * Who uses it: ChapterEditorPage. What it calls: useMyPictureStates and useMyEmbeds for the
 * text's pictures and cards.
 */
import { useEffect, useRef } from 'react';

import { Button } from '@/components/ui/Button';
import { useMyEmbeds } from '@/features/embeds/hooks/useEmbeds';
import { useMyPictureStates } from '@/features/pictures/hooks/useChapterPictures';
import { ChapterText } from '@/features/reading/components/ChapterText';
import { embedIdsIn } from '@/lib/chapter-embeds';
import { pictureIdsIn } from '@/lib/chapter-pictures';
import { useEditorTranslation } from '../registerEditorTranslations';
import { languageAttributes } from '@/lib/text-direction';

/** What the dialog needs. */
export interface ChapterPreviewDialogProps {
  isOpen: boolean;
  title: string;
  /** The body as Markdown, read from the editor when the dialog opens. */
  markdown: string;
  /** True for a poem, drawn line by line as the reader will see it (MUST-2). */
  isPoem: boolean;
  /** True for a centred poem (LAYOUTS-4). */
  isCentredPoem?: boolean;
  /** True when the poem shows its line numbers to readers (board D15's switch). */
  hasLineNumbers?: boolean;
  /** True for a play, drawn with the names column as the reader will see it (LAYOUTS-3). */
  isPlay?: boolean;
  /** True for a film script (S1-E3-25). */
  isScript?: boolean;
  language: string;
  onClose: () => void;
}

/** Opens and closes the native dialog as `isOpen` changes, and answers its ref. */
function useNativeDialog(isOpen: boolean) {
  const dialogRef = useRef<HTMLDialogElement>(null);
  useEffect(() => {
    const dialog = dialogRef.current;
    if (dialog === null) return;
    if (isOpen && !dialog.open) dialog.showModal();
    if (!isOpen && dialog.open) dialog.close();
  }, [isOpen]);
  return dialogRef;
}

/**
 * Renders the dialog.
 *
 * @returns the dialog element (closed when isOpen is false)
 */
export function ChapterPreviewDialog({
  isOpen,
  title,
  markdown,
  isPoem,
  isCentredPoem = false,
  hasLineNumbers = false,
  isPlay = false,
  isScript = false,
  language,
  onClose,
}: ChapterPreviewDialogProps) {
  const { t } = useEditorTranslation();
  const dialogRef = useNativeDialog(isOpen);
  const { pictures } = useMyPictureStates(pictureIdsIn(markdown));
  const { embeds } = useMyEmbeds(embedIdsIn(markdown));

  return (
    <dialog
      ref={dialogRef}
      aria-labelledby="chapter-preview-heading"
      onClose={onClose}
      className="m-auto w-[min(94vw,820px)] rounded-card border border-border bg-surface p-4 lg:p-12 text-ink shadow-card backdrop:bg-ink/40"
    >
      <div className="flex flex-col gap-4">
        <div className="flex flex-wrap items-center justify-between gap-3">
          <h2 id="chapter-preview-heading" className="m-0 eyebrow">
            {t('preview.heading')}
          </h2>
          <Button variant="secondary" onClick={onClose}>
            {t('preview.close')}
          </Button>
        </div>
        <p className="m-0 type-meta text-ink-muted">{t('preview.note')}</p>
        {/* The reader's own column and story font (S1-E3-22): the title starts where the text does,
            and the letters are the ones readers get before they change anything. */}
        <div data-reading-font="serif" className="mx-auto flex w-full max-w-[680px] flex-col gap-4">
          <h2 {...languageAttributes(language)} className="m-0 type-title text-ink-heading">
            {title}
          </h2>
          <ChapterText
            markdown={markdown}
            isPoem={isPoem}
            isCentredPoem={isCentredPoem}
            hasLineNumbers={hasLineNumbers}
            isPlay={isPlay}
            isScript={isScript}
            language={language}
            className="tmc-chapter-text--reader"
            pictures={pictures}
            embeds={embeds}
          />
        </div>
      </div>
    </dialog>
  );
}
