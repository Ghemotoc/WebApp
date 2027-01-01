/**
 * SplitChapterDialog: where the second part of a chapter starts, and its title (story S1-E3-31,
 * board D26).
 *
 * The list holds every paragraph by its first words, with the scene breaks named, and opens at the
 * place nearest the middle. The line under it says how long both parts are, and which one is still
 * too long; splitting is allowed all the same, because that part can be split again.
 * Who shows it: ReviewStep. What it calls: splitPointsOf, suggestedPoint and splitBlocks.
 */
import { useEffect, useMemo, useRef, useState } from 'react';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { Sheet } from '@/components/ui/Sheet';
import { TextInput } from '@/components/ui/TextInput';
import { editorDocumentToMarkdown, type EditorNode } from '@/features/writing/lib/chapterMarkdown';
import { useWritingLanguage } from '@/lib/writing-language';
import { MAXIMUM_CHAPTER_CHARACTERS, MAXIMUM_CHAPTER_TITLE_LENGTH } from '@/schemas/chapter';

import type { ReviewChapter } from '../lib/reviewChapters';
import { splitBlocks, splitPointsOf, suggestedPoint, type SplitPoint } from '../lib/splitChapter';
import { useImportTranslation } from '../registerManuscriptImportTranslations';

/** What the dialog needs. */
interface SplitChapterDialogProps {
  chapter: ReviewChapter;
  /** Its place in the list, for a chapter without a title. */
  number: number;
  onSplit: (id: string, point: SplitPoint, secondTitle: string) => void;
  onClose: () => void;
}

/** How long a part is once it is saved. */
function lengthOf(blocks: EditorNode[]): number {
  return editorDocumentToMarkdown({ type: 'doc', content: blocks }).length;
}

/** The size of both parts, and which one is still too long. */
function PartSizes({ blocks, point }: { blocks: EditorNode[]; point: SplitPoint }) {
  const { t } = useImportTranslation();
  const sizes = useMemo(() => {
    const parts = splitBlocks(blocks, point);
    return { first: lengthOf(parts.first), second: lengthOf(parts.second) };
  }, [blocks, point]);
  return (
    <p role="status" className="m-0 type-meta text-ink-muted">
      {t('split.sizes', sizes)}
      {sizes.first > MAXIMUM_CHAPTER_CHARACTERS && ` ${t('split.firstTooLong')}`}
      {sizes.second > MAXIMUM_CHAPTER_CHARACTERS && ` ${t('split.secondTooLong')}`}
    </p>
  );
}

/** The paragraphs as radio buttons, scrolled to the chosen one when the dialog opens. */
function PlaceList(props: {
  points: SplitPoint[];
  chosenKey: string;
  onChoose: (key: string) => void;
}) {
  const { t } = useImportTranslation();
  const writingLanguage = useWritingLanguage();
  const chosenRef = useRef<HTMLInputElement>(null);
  useEffect(() => {
    // Only on opening: after that the writer scrolls.
    chosenRef.current?.scrollIntoView({ block: 'center' });
    chosenRef.current?.focus({ preventScroll: true });
  }, []);
  return (
    <fieldset className="m-0 min-w-0 border-0 p-0">
      <legend className="mb-2 p-0 type-label font-semibold text-ink-heading">
        {t('split.startsAt')}
      </legend>
      <div className="max-h-[min(320px,35vh)] overflow-y-auto rounded-field border border-border bg-page px-4 py-2">
        {props.points.map((point) => (
          <div key={point.key}>
            {point.isAfterSceneBreak && (
              <p className="m-0 py-1 pl-8 type-meta text-ink-muted">{t('split.sceneBreak')}</p>
            )}
            <label className="flex min-h-8 cursor-pointer items-start gap-2 py-1 type-body text-ink">
              <input
                ref={point.key === props.chosenKey ? chosenRef : undefined}
                type="radio"
                name="split-place"
                value={point.key}
                checked={point.key === props.chosenKey}
                onChange={() => props.onChoose(point.key)}
                className="size-6 shrink-0 cursor-pointer accent-(--link)"
              />
              <span {...writingLanguage} className="min-w-0 wrap-anywhere">
                {point.firstWords}
              </span>
            </label>
          </div>
        ))}
      </div>
    </fieldset>
  );
}

/**
 * Renders the dialog.
 *
 * @returns the open dialog
 */
export function SplitChapterDialog(props: SplitChapterDialogProps) {
  const { t } = useImportTranslation();
  const { chapter, onClose } = props;
  const points = useMemo(() => splitPointsOf(chapter.blocks), [chapter.blocks]);
  const [chosenKey, setChosenKey] = useState(
    () => suggestedPoint(chapter.blocks, points)?.key ?? '',
  );
  const title = chapter.title || t('review.untitled', { number: props.number });
  const [secondTitle, setSecondTitle] = useState(() =>
    t('split.filledTitle', { title }).slice(0, MAXIMUM_CHAPTER_TITLE_LENGTH),
  );
  const point = points.find(({ key }) => key === chosenKey);
  if (point === undefined) return null;
  return (
    <Sheet isOpen isWide placement="centre" title={t('split.title', { title })} onClose={onClose}>
      <form
        className="flex min-w-0 flex-col gap-4"
        onSubmit={(event) => {
          event.preventDefault();
          props.onSplit(chapter.id, point, secondTitle);
        }}
      >
        <PlaceList points={points} chosenKey={chosenKey} onChoose={setChosenKey} />
        <TextInput
          id="split-second-title"
          label={t('split.partTitle')}
          value={secondTitle}
          maxLength={MAXIMUM_CHAPTER_TITLE_LENGTH}
          onChange={(event) => setSecondTitle(event.target.value)}
        />
        <PartSizes blocks={chapter.blocks} point={point} />
        <ButtonRow>
          <Button type="submit">{t('split.button')}</Button>
          <Button variant="secondary" onClick={onClose}>
            {t('review.cancel')}
          </Button>
        </ButtonRow>
      </form>
    </Sheet>
  );
}
