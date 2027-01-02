/**
 * ChooseFileStep: step 1 of the import, the box a writer drops a file in or chooses one from
 * (story S1-E3-31, board D24).
 *
 * While the file is read the box shows its name, a bar and Cancel; a screen reader hears the start
 * and the result, not the bar. A file that doesn't work leaves the box as it is, says why under the
 * button and puts the focus back on it, so the next file is one press away.
 * Who shows it: ImportManuscriptPage. What it calls: read and cancel of useManuscriptFile.
 */
import { useEffect, useRef } from 'react';
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { cn } from '@/lib/utils';

import type { ShownProblem, useManuscriptFile } from '../hooks/useManuscriptFile';
import { MAXIMUM_CHAPTERS } from '../lib/importLimits';
import { useImportTranslation } from '../registerManuscriptImportTranslations';

/** The endings the file window offers; the content is checked after that. */
const ACCEPTED_FILES = '.docx,.pdf,.odt,.rtf,.epub,.html,.htm,.xhtml,.txt,.md,.markdown';

/** What the step needs. */
interface ChooseFileStepProps {
  file: ReturnType<typeof useManuscriptFile>;
  /** True while a file is held over the page. */
  isOver: boolean;
  /** Where Cancel leads. */
  backTo: string;
}

/** The plain message for a file that didn't work. */
function useProblemWords(problem: ShownProblem): string {
  const { t } = useImportTranslation();
  if (problem.kind === 'tooMany') {
    return t('counted.tooMany', { count: problem.count, limit: MAXIMUM_CHAPTERS });
  }
  const extension = 'extension' in problem ? problem.extension : '';
  return t(`problems.${problem.kind}`, { extension });
}

/** The problem under the button. */
function FileProblemLine({ problem }: { problem: ShownProblem }) {
  return (
    <p role="alert" className="m-0 flex items-start gap-2 type-body text-destructive">
      <ActionIcon name="info" size={16} className="mt-1 shrink-0" />
      <span className="min-w-0 wrap-anywhere">{useProblemWords(problem)}</span>
    </p>
  );
}

/** The box while a file is read. */
function ReadingBox({ fileName, onCancel }: { fileName: string; onCancel: () => void }) {
  const { t } = useImportTranslation();
  const cancelRef = useRef<HTMLButtonElement>(null);
  // "Choose a file" is gone while the file is read, so the focus moves to the one button left.
  useEffect(() => cancelRef.current?.focus(), []);
  return (
    <>
      <p role="status" className="m-0 flex items-start gap-3 type-subheading text-ink-heading">
        <ActionIcon name="document" size={24} className="shrink-0" />
        <span className="min-w-0 wrap-anywhere">{t('import.reading', { fileName })}</span>
      </p>
      <div
        role="progressbar"
        aria-label={t('import.reader.reading')}
        className="h-1 overflow-hidden rounded-full bg-tint"
      >
        <div className="h-full w-full animate-pulse bg-chip-on motion-reduce:animate-none" />
      </div>
      <Button ref={cancelRef} variant="secondary" className="self-start" onClick={onCancel}>
        {t('review.cancel')}
      </Button>
    </>
  );
}

/** The box while no file is read: what it takes, the button, the rights line and a problem. */
function EmptyBox({ file }: Pick<ChooseFileStepProps, 'file'>) {
  const { t } = useImportTranslation();
  const inputRef = useRef<HTMLInputElement>(null);
  const buttonRef = useRef<HTMLButtonElement>(null);
  const { problem, wasCancelled } = file;
  // The writer's next step is another file.
  useEffect(() => {
    if (problem !== null || wasCancelled) buttonRef.current?.focus();
  }, [problem, wasCancelled]);
  return (
    <>
      <p className="m-0 flex items-center gap-3 type-subheading text-ink-heading">
        <ActionIcon name="document" size={24} className="shrink-0" />
        {t('import.box.title')}
      </p>
      <p className="m-0 type-meta text-ink-muted">{t('import.box.kinds')}</p>
      <div className="flex flex-wrap items-center gap-x-4 gap-y-3">
        <Button ref={buttonRef} onClick={() => inputRef.current?.click()}>
          <ActionIcon name="import" size={20} />
          {t('import.steps.choose')}
        </Button>
        <p className="m-0 min-w-0 flex-[1_1_240px] type-meta text-ink-muted">
          {t('import.box.rights')}
        </p>
      </div>
      {/* Hidden: the button opens it, so the page has one control for it, not two. */}
      <input
        ref={inputRef}
        type="file"
        accept={ACCEPTED_FILES}
        hidden
        data-testid="manuscript-file"
        onChange={(event) => {
          const chosen = event.target.files?.[0];
          // Emptied, so the same file can be chosen again after it was saved anew.
          event.target.value = '';
          if (chosen !== undefined) file.read(chosen);
        }}
      />
      {problem !== null && <FileProblemLine problem={problem} />}
    </>
  );
}

/**
 * Renders the step.
 *
 * @returns the box, the line about the file and Cancel
 */
export function ChooseFileStep({ file, isOver, backTo }: ChooseFileStepProps) {
  const { t } = useImportTranslation();
  return (
    <>
      <div
        className={cn(
          'flex flex-col gap-4 rounded-card border bg-surface p-6',
          isOver ? 'border-link' : 'border-border',
        )}
      >
        {file.readingName === null ? (
          <EmptyBox file={file} />
        ) : (
          <ReadingBox fileName={file.readingName} onCancel={file.cancel} />
        )}
      </div>
      <p className="m-0 type-body">{t('import.box.kept')}</p>
      <div className="border-t border-border pt-6">
        <Link to={backTo} className={buttonClassName({ variant: 'text' })}>
          {t('review.cancel')}
        </Link>
      </div>
    </>
  );
}
