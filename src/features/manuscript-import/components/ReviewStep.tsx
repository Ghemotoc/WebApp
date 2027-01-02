/**
 * ReviewStep: step 2 of the import, the chapters that were found (story S1-E3-31, board D25).
 *
 * Above the list: how many chapters and words, that nothing is saved yet, and what was left out of
 * the file. Under it: "Save 11 drafts", which is never grey; pressed while a chapter is too long, it
 * says so in that row.
 * Who shows it: ImportManuscriptPage. What it calls: ReviewRow, SplitChapterDialog and the changes of
 * useReview.
 */
import { Link } from 'react-router';

import { BoxNote } from '@/components/ui/BoxNote';
import { Button } from '@/components/ui/Button';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { Chip } from '@/components/ui/Chip';
import { Notice } from '@/components/ui/Notice';

import type { ReadManuscript } from '../hooks/useManuscriptFile';
import type { Review } from '../hooks/useReview';
import { useRowFocus } from '../hooks/useRowFocus';
import { isTooLong } from '../lib/reviewChapters';
import { useImportTranslation } from '../registerManuscriptImportTranslations';

import { ReviewRow } from './ReviewRow';
import { SplitChapterDialog } from './SplitChapterDialog';

/** What the step needs. */
interface ReviewStepProps {
  manuscript: ReadManuscript;
  review: Review;
  /** Where Cancel leads. */
  backTo: string;
  onSave: () => void;
  onChooseAnother: () => void;
  /** A PDF only: reads it again with lines kept or joined. */
  onSwitchLines: () => void;
  /** True once that switch has undone a split or a join. */
  hasLostCuts: boolean;
}

/** What didn't come along, and that no headings were found: one line each. */
function ImportNotes({ manuscript, review }: Pick<ReviewStepProps, 'manuscript' | 'review'>) {
  const { t } = useImportTranslation();
  const { pictures, comments, hasDeletedText } = manuscript.leftOut;
  const notes = [
    // Once the writer has split the text, the note has done its job.
    !manuscript.hasHeadings && review.chapters.length === 1 && t('problems.noHeadings'),
    pictures > 0 && t('counted.leftOutPictures', { count: pictures }),
    comments > 0 && t('counted.leftOutComments', { count: comments }),
    hasDeletedText && t('review.trackedChanges'),
  ].filter((note) => note !== false);
  if (notes.length === 0) return null;
  return (
    <BoxNote>
      {notes.map((note) => (
        <span key={note} className="block">
          {note}
        </span>
      ))}
    </BoxNote>
  );
}

/** For a PDF: the warning that it can come out wrong, and the switch that keeps every line. */
function PdfChoice(props: Pick<ReviewStepProps, 'manuscript' | 'onSwitchLines' | 'hasLostCuts'>) {
  const { t } = useImportTranslation();
  const { pdf } = props.manuscript;
  if (pdf === undefined) return null;
  return (
    <div className="flex flex-col items-start gap-3">
      <BoxNote>{t('review.pdfNote')}</BoxNote>
      <Chip isPressed={pdf.keepsLines} onPressedChange={props.onSwitchLines}>
        {t('review.keepLines')}
      </Chip>
      <p role="status" className="m-0 type-meta text-ink-muted">
        {props.hasLostCuts ? t('review.cutsUndone') : t('review.keepLinesHint')}
      </p>
    </div>
  );
}

/** "12 chapters, 68,100 words. Nothing is saved yet.", read again after each change. */
function CountLine({ review }: Pick<ReviewStepProps, 'review'>) {
  const { t } = useImportTranslation();
  const words = review.kept.reduce((sum, chapter) => sum + chapter.words, 0);
  return (
    <p role="status" className="m-0 type-body">
      {t('counted.chapters', { count: review.kept.length })}
      {' · '}
      {t('counted.words', { count: words })}
      {' · '}
      {t('review.notSaved')}
    </p>
  );
}

/**
 * Renders the step.
 *
 * @returns the counts, the notes, the list, the buttons and the split dialog
 */
export function ReviewStep(props: ReviewStepProps) {
  const { t } = useImportTranslation();
  const { review } = props;
  const listRef = useRowFocus(review.focusWish);
  const firstTooLong = review.problem === 'tooLong' ? review.chapters.find(isTooLong) : undefined;
  return (
    <>
      <CountLine review={review} />
      <ImportNotes manuscript={props.manuscript} review={review} />
      <PdfChoice
        manuscript={props.manuscript}
        onSwitchLines={props.onSwitchLines}
        hasLostCuts={props.hasLostCuts}
      />
      <ol ref={listRef} className="m-0 list-none border-t border-hairline p-0">
        {review.chapters.map((chapter, index) => (
          <ReviewRow
            key={chapter.id}
            chapter={chapter}
            number={index + 1}
            review={review}
            mustSplit={chapter.id === firstTooLong?.id}
          />
        ))}
      </ol>
      {review.problem === 'allLeftOut' && <Notice tone="error">{t('review.allLeftOut')}</Notice>}
      <div className="mt-8 flex flex-wrap items-center gap-x-4 gap-y-3 border-t border-border pt-6">
        <Button onClick={props.onSave}>
          {t('counted.saveDrafts', { count: review.kept.length })}
        </Button>
        <Button variant="secondary" onClick={props.onChooseAnother}>
          {t('review.chooseAnother')}
        </Button>
        <Link to={props.backTo} className={buttonClassName({ variant: 'text' })}>
          {t('review.cancel')}
        </Link>
      </div>
      {review.splitting !== null && (
        <SplitChapterDialog
          key={review.splitting.id}
          chapter={review.splitting}
          number={review.chapters.indexOf(review.splitting) + 1}
          onSplit={review.split}
          onClose={review.closeSplit}
        />
      )}
    </>
  );
}
