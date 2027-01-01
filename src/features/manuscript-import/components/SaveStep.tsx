/**
 * SaveStep: step 3 of the import, the chapters being saved one by one (story S1-E3-31, board D27).
 *
 * While it runs: "Saving chapter 8 of 12" and a bar. When it stops: what is saved, what isn't, and a
 * button that saves the rest. When all are saved, the page moves on to the story's chapters.
 * Who shows it: ImportManuscriptPage. What it calls: saveRest of useManuscriptImport.
 */
import { useId } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { MetaLine } from '@/components/ui/MetaLine';
import { Notice } from '@/components/ui/Notice';

import type { ManuscriptImport } from '../hooks/useManuscriptImport';
import type { SaveProblem } from '../hooks/useSaveChapters';
import { useImportTranslation } from '../registerManuscriptImportTranslations';

import { ChapterLine } from './ChapterLine';

/** What the step needs. */
interface SaveStepProps {
  saving: ManuscriptImport['saving'];
  chapters: ManuscriptImport['review']['kept'];
  /** The story's Chapters page. */
  backTo: string;
  onSaveRest: () => void;
}

/** "Saving chapter 8 of 12" over its bar. */
function SavingProgress({ savedCount, total }: { savedCount: number; total: number }) {
  const { t } = useImportTranslation();
  const labelId = useId();
  return (
    <div className="flex flex-col gap-2">
      <p id={labelId} className="m-0 type-label text-ink-heading">
        {t('saving.progress', { number: Math.min(savedCount + 1, total), total })}
      </p>
      <progress
        className="tmc-atlas-progress h-2 w-full"
        max={total}
        value={savedCount}
        aria-labelledby={labelId}
      />
    </div>
  );
}

/** Why it stopped, and what is saved. */
function StoppedNotice({ problem, savedCount }: { problem: SaveProblem; savedCount: number }) {
  const { t } = useImportTranslation();
  const { t: tWriting } = useTranslation('writing');
  if (problem === 'notActive') {
    return <Notice tone="error">{tWriting('newStory.notActive')}</Notice>;
  }
  return (
    <Notice tone="error">
      {savedCount === 0 ? t('saving.stoppedNone') : t('counted.stopped', { count: savedCount })}
    </Notice>
  );
}

/** The chapters, each saved or not saved yet. */
function SavedList({
  chapters,
  savedIds,
}: Pick<SaveStepProps, 'chapters'> & {
  savedIds: ReadonlySet<string>;
}) {
  const { t } = useImportTranslation();
  return (
    <ol className="m-0 list-none border-t border-hairline p-0">
      {chapters.map((chapter, index) => {
        const isSaved = savedIds.has(chapter.id);
        return (
          <ChapterLine
            key={chapter.id}
            id={chapter.id}
            number={index + 1}
            title={chapter.title || t('review.untitled', { number: index + 1 })}
            end={isSaved && <ActionIcon name="check" size={20} className="text-ink-heading" />}
          >
            <MetaLine
              facts={[
                { text: t(isSaved ? 'saving.rowSaved' : 'saving.rowNotSaved'), kind: 'state' },
                { text: t('counted.words', { count: chapter.words }) },
              ]}
            />
          </ChapterLine>
        );
      })}
    </ol>
  );
}

/**
 * Renders the step.
 *
 * @returns the progress or the notice, the list and, after a stop, the buttons
 */
export function SaveStep({ saving, chapters, backTo, onSaveRest }: SaveStepProps) {
  const { t } = useImportTranslation();
  const savedCount = saving.savedIds.size;
  return (
    <>
      {saving.problem === null ? (
        <SavingProgress savedCount={savedCount} total={chapters.length} />
      ) : (
        <StoppedNotice problem={saving.problem} savedCount={savedCount} />
      )}
      <SavedList chapters={chapters} savedIds={saving.savedIds} />
      {saving.problem !== null && (
        <div className="mt-8 flex flex-wrap items-center gap-x-4 gap-y-3 border-t border-border pt-6">
          <Button onClick={onSaveRest}>
            {savedCount === 0
              ? t('saving.tryAgain')
              : t('counted.saveRest', { count: chapters.length - savedCount })}
          </Button>
          <Link to={backTo} className={buttonClassName({ variant: 'secondary' })}>
            {t('saving.openStory')}
          </Link>
        </div>
      )}
    </>
  );
}
