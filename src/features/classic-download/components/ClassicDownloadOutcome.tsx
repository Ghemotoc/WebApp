/**
 * ClassicDownloadOutcome: the last step of the Download dialog: the file's name, or what went wrong
 * and Try again (story S1-E5-31, board B29b).
 *
 * Who shows it: ClassicDownloadDialog. What it calls: Notice and ButtonRow.
 */
import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { Notice } from '@/components/ui/Notice';
import { unitContext, type ChapterUnit } from '@/lib/chapter-kinds';

import type { ClassicDownloadState } from '../hooks/useClassicDownloadRun';
import { useFocusFirstButton } from '../hooks/useFocusFirstButton';
import type { ClassicDownloadChoice } from '../lib/downloadClassic';
import { useClassicDownloadTranslation } from '../registerClassicDownloadTranslations';

/** The states this step shows. */
type OutcomeState = Extract<ClassicDownloadState, { phase: 'saved' | 'failed' | 'unavailable' }>;

/** What the step needs. */
interface ClassicDownloadOutcomeProps {
  state: OutcomeState;
  unit: ChapterUnit;
  onTryAgain: (choice: ClassicDownloadChoice) => void;
  onClose: () => void;
}

/** What happened, in one box. */
function OutcomeNotice({ state, unit }: { state: OutcomeState; unit: ChapterUnit }) {
  const { t } = useClassicDownloadTranslation();
  if (state.phase === 'saved') {
    return (
      <Notice tone="success">
        {/* Two lines: the file's name ends without a full stop, so it can be copied as it is. */}
        <strong className="block font-semibold">{t('saved', { fileName: state.fileName })}</strong>
        {t(`savedHint.${state.choice.format}`)}
      </Notice>
    );
  }
  if (state.phase === 'unavailable') return <Notice tone="error">{t('unavailable')}</Notice>;
  // A chapter that didn't arrive points at the connection; any other fault doesn't.
  if (state.stoppedAt === null) {
    return (
      <Notice tone="error" title={t('notMade')}>
        {t('nothingSavedTryAgain')}
      </Notice>
    );
  }
  const isWholeBook = state.choice.chapterCode === null;
  return (
    <Notice
      tone="error"
      title={
        isWholeBook
          ? t('stoppedAt', { number: state.stoppedAt, ...unitContext(unit) })
          : t('notMade')
      }
    >
      {t('nothingSaved')}
    </Notice>
  );
}

/**
 * Renders the outcome.
 *
 * @returns the box and its buttons
 */
export function ClassicDownloadOutcome(props: ClassicDownloadOutcomeProps) {
  const { t } = useClassicDownloadTranslation();
  const { state } = props;
  const boxRef = useFocusFirstButton();
  const isFailed = state.phase === 'failed';
  return (
    <div ref={boxRef} className="flex flex-col gap-4">
      {/* A long file name without spaces breaks inside the box instead of widening it. */}
      <div className="wrap-anywhere">
        <OutcomeNotice state={state} unit={props.unit} />
      </div>
      <ButtonRow>
        {isFailed && (
          <Button onClick={() => props.onTryAgain(state.choice)}>{t('tryAgain')}</Button>
        )}
        <Button variant="secondary" onClick={props.onClose}>
          {t('close')}
        </Button>
      </ButtonRow>
    </div>
  );
}
