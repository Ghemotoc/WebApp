/**
 * PublishControls: the "Show from" date, Save draft and Publish, under every website editor
 * (story S1-E11-06 criteria 5 and 6; architecture 1.8.6 steps 3 and 4).
 *
 * A version goes live at 00:00 Romanian time on its "show from" date, or within a minute when
 * the date is today; until then the current version stays up. Save draft changes nothing on the
 * website. The date is the shared DateTimeField, as on every staff schedule (S1-E11-49
 * criterion 2), and a refused Publish puts the focus on the first field it names (criterion 5).
 * Who uses it: HomePageEditor, NoticeEditor, HelpPageForm and QuestionForm. What it calls:
 * DateTimeField, EditorFeedback and useFocusFirstProblem.
 */
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { DateTimeField } from '@/components/ui/DateTimeField';
import { useFocusFirstProblem } from '@/features/staff/hooks/useFocusFirstProblem';

import type { DraftInput } from '../../api/websiteContentStore';
import type { WebsiteEditorState } from '../../hooks/useWebsiteEditor';

import { EditorFeedback } from './EditorFeedback';

/** What the controls need. */
interface PublishControlsProps {
  idPrefix: string;
  /** The version as the form holds it now; its "show from" date is the date field. */
  draft: DraftInput;
  onShowFromChange: (date: string) => void;
  today: string;
  state: WebsiteEditorState;
  labelOf: (field: string) => string;
}

/**
 * Renders the controls and the feedback.
 *
 * @returns the publish block
 */
export function PublishControls({
  idPrefix,
  draft,
  onShowFromChange,
  today,
  state,
  labelOf,
}: PublishControlsProps) {
  const { t } = useTranslation('websiteAdmin');
  const showFrom = draft.showFrom ?? today;
  // Step 1: a refusal puts the focus on the first field it names.
  const insideRef = useFocusFirstProblem(state.failure);
  return (
    <div ref={insideRef} className="flex flex-col gap-3 border-t border-hairline pt-4">
      <div className="flex flex-wrap items-end gap-3">
        {/* Step 2: the day it goes live; a website version always starts at 00:00 Romanian time
            (architecture 1.8.6), so the field asks for the day only. */}
        <div className="w-[200px]">
          <DateTimeField
            id={`${idPrefix}-show-from`}
            isDateOnly
            dateLabel={t('showFrom')}
            value={{ date: showFrom, time: '' }}
            onChange={(value) => onShowFromChange(value.date)}
          />
        </div>
        <Button
          variant="secondary"
          disabled={state.isActing}
          onClick={() => void state.act({ kind: 'save', draft })}
        >
          {t('saveDraft')}
        </Button>
        <Button
          disabled={state.isActing}
          onClick={() => void state.act({ kind: 'publish', draft })}
        >
          {showFrom > today ? t('schedule') : t('publish')}
        </Button>
      </div>
      <p className="m-0 type-body text-ink-muted">{t('showFromHint')}</p>
      <EditorFeedback state={state} labelOf={labelOf} />
    </div>
  );
}
