/**
 * ClassicDownloadProgress: the second step of the Download dialog: the bar, "12 of 48 chapters" and
 * Stop (story S1-E5-31, board B29b).
 *
 * The bar counts chapters that really arrived; it never moves by itself. Stop saves nothing.
 * Who shows it: ClassicDownloadDialog. What it calls: nothing but its texts.
 */
import { useId } from 'react';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { unitContext, type ChapterUnit } from '@/lib/chapter-kinds';

import { useFocusFirstButton } from '../hooks/useFocusFirstButton';
import type { ClassicDownloadChoice } from '../lib/downloadClassic';
import { useClassicDownloadTranslation } from '../registerClassicDownloadTranslations';

/** What the step needs. */
interface ClassicDownloadProgressProps {
  format: ClassicDownloadChoice['format'];
  arrived: number;
  total: number;
  unit: ChapterUnit;
  onStop: () => void;
}

/**
 * Renders the progress.
 *
 * @returns the line, the bar, the count and Stop
 */
export function ClassicDownloadProgress(props: ClassicDownloadProgressProps) {
  const { t } = useClassicDownloadTranslation();
  const { arrived, total } = props;
  const boxRef = useFocusFirstButton();
  const labelId = useId();
  const countId = useId();
  return (
    <div ref={boxRef} className="flex flex-col gap-4">
      <div className="flex flex-col gap-2">
        {/* Read out once; the bar's value answers whoever asks, so no chapter interrupts. */}
        <p id={labelId} role="status" className="m-0 type-label text-ink-heading">
          {t(`working.${props.format}`)}
        </p>
        <progress
          className="tmc-atlas-progress h-2 w-full"
          max={total}
          value={arrived}
          aria-labelledby={labelId}
          aria-describedby={countId}
        />
        <p id={countId} className="m-0 type-meta text-ink-muted">
          {t('progress', { arrived, count: total, ...unitContext(props.unit) })}
        </p>
      </div>
      <ButtonRow>
        <Button variant="secondary" onClick={props.onStop}>
          {t('stop')}
        </Button>
      </ButtonRow>
    </div>
  );
}
