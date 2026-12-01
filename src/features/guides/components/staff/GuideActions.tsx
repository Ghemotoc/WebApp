/**
 * GuideActions: the "Show from" date and the buttons under a guide, area or author form: Save
 * draft, Ask for review, Publish and Take down (story GUIDES-4; staff board S11).
 *
 * Content editors save and ask for a review; only the owner and admins see Publish and Take down
 * (architecture 1.8.3; the database refuses everyone else anyway). When a publish is refused, the
 * list of fields to fix shows under the buttons and the focus moves to the first field named
 * (GUIDES-4 criterion 2).
 * Who shows it: GuideForm, GuideAreaForm and GuideAuthorForm. What it calls: the editor's act().
 */
import { useEffect } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { TextInput } from '@/components/ui/TextInput';
import { EditorFeedback } from '@/features/website/components/staff/EditorFeedback';

import type { GuideDraftInput } from '../../api/staff/guideEditor';
import type { GuideEditorAction, GuideEditorState } from '../../hooks/useGuideEditor';
import type { GuideEditorEntry } from '../../lib/guideEditorLists';
import { guideFieldIdOf } from '../../lib/guideForm';

/** What the actions need. */
export interface GuideActionsProps {
  draft: GuideDraftInput;
  /** The entry as stored, or null for a new one. */
  entry: GuideEditorEntry | null;
  /** True once the form differs from the stored draft. */
  isChanged: boolean;
  onShowFromChange: (date: string) => void;
  today: string;
  state: GuideEditorState;
  mayPublish: boolean;
  labelOf: (path: string) => string;
  /** Runs an action; the form uses it to remember a new entry's address once saved. */
  onAct: (action: GuideEditorAction) => void;
}

/**
 * Moves the focus to the first field a refused publish named, once the failure arrives.
 *
 * @param state - the editor state
 */
function useFocusFirstProblem(state: GuideEditorState): void {
  const firstField = state.failure?.problems[0]?.field ?? null;
  useEffect(() => {
    if (firstField === null) return;
    document.getElementById(guideFieldIdOf(firstField))?.focus();
  }, [firstField, state.failure]);
}

/**
 * What the buttons need to know about the draft.
 *
 * @returns its id, whether it waits for a review unchanged, and whether it goes live later
 */
function draftFactsOf({ draft, entry, isChanged, today }: GuideActionsProps) {
  const draftId = entry?.versions.draft?.id ?? null;
  const isWaiting = entry?.review?.state === 'waiting' && !isChanged;
  return { draftId, isWaiting, isScheduled: (draft.showFrom ?? today) > today };
}

/**
 * The buttons for an entry that is (or will be) a draft.
 *
 * @returns the buttons
 */
function DraftButtons(props: GuideActionsProps) {
  const { t } = useTranslation('guidesAdmin');
  const { t: tWebsite } = useTranslation('websiteAdmin');
  const { draft, isChanged, state, mayPublish, onAct } = props;
  const { draftId, isWaiting, isScheduled } = draftFactsOf(props);
  return (
    <div className="flex flex-wrap items-center gap-3">
      <Button
        variant="secondary"
        disabled={state.isActing}
        onClick={() => onAct({ kind: 'save', draft })}
      >
        {tWebsite('saveDraft')}
      </Button>
      {draft.kind === 'guide' && !isWaiting && (
        <Button
          variant="secondary"
          disabled={state.isActing}
          onClick={() => onAct({ kind: 'askReview', draft, draftId, isChanged })}
        >
          {t('review.askReview')}
        </Button>
      )}
      {mayPublish && (
        <Button
          disabled={state.isActing}
          onClick={() => onAct({ kind: 'publish', draft, draftId, isChanged })}
        >
          {isScheduled ? tWebsite('schedule') : tWebsite('publish')}
        </Button>
      )}
    </div>
  );
}

/**
 * Renders the date, the buttons and the feedback.
 *
 * @returns the publish block
 */
export function GuideActions(props: GuideActionsProps) {
  const { t } = useTranslation('guidesAdmin');
  const { t: tWebsite } = useTranslation('websiteAdmin');
  const { draft, entry, onShowFromChange, today, state, mayPublish, labelOf, onAct } = props;
  useFocusFirstProblem(state);
  const title = labelOf('title');
  return (
    <div className="flex flex-col gap-3 border-t border-hairline pt-4">
      <div className="flex flex-wrap items-end gap-3">
        <div className="w-[200px]">
          <TextInput
            id="guide-field-show-from"
            type="date"
            label={tWebsite('showFrom')}
            min={today}
            value={draft.showFrom ?? today}
            onChange={(event) => onShowFromChange(event.target.value)}
          />
        </div>
        <DraftButtons {...props} />
        {mayPublish && entry?.versions.live != null && (
          <Button
            variant="destructive"
            disabled={state.isActing}
            aria-label={t('takeDownLabel', { title: draft.entryKey || title })}
            onClick={() =>
              onAct({
                kind: 'remove',
                guideKind: draft.kind,
                entryKey: draft.entryKey,
                languageCode: draft.languageCode,
              })
            }
          >
            {t('takeDown')}
          </Button>
        )}
      </div>
      <p className="m-0 type-body text-ink-muted">
        {mayPublish ? tWebsite('showFromHint') : t('publishHint')}
      </p>
      <EditorFeedback state={state} labelOf={labelOf} />
    </div>
  );
}
